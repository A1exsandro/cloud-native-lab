#!/usr/bin/env bash
# Restore test for the encrypted off-site MinIO backups.
#
# Decrypts each bucket archive into a RAM-backed directory, uploads it to a
# throwaway local MinIO container (bound to 127.0.0.1, random credentials,
# removed at the end) and compares every object's key, size and ETag (MD5)
# with production, read through the read-only backup identity. Nothing is
# written to production.
#
# Usage: scripts/minio-restore-test.sh [<backup timestamp>]   (default: latest)
#
# Environment (defaults in brackets):
#   MINIO_URL        [https://s3.nst.art.br]
#   BUCKETS          [vocabulary-audio vocabulary-images]
#   CREDENTIALS_FILE [~/.config/cloud-native-lab/minio-backup-reader]
#   BACKUP_REPO_DIR  [~/backups/cloud-native-lab-backups]
#   PASSPHRASE_FILE  [~/.config/cloud-native-lab/backup-passphrase]
#   MINIO_IMAGE      [registry.nst.art.br/minio-community:7aac2a2]  the image the cluster runs
set -euo pipefail
umask 077

MINIO_URL="${MINIO_URL:-https://s3.nst.art.br}"
BUCKETS="${BUCKETS:-vocabulary-audio vocabulary-images}"
CREDENTIALS_FILE="${CREDENTIALS_FILE:-$HOME/.config/cloud-native-lab/minio-backup-reader}"
BACKUP_REPO_DIR="${BACKUP_REPO_DIR:-$HOME/backups/cloud-native-lab-backups}"
PASSPHRASE_FILE="${PASSPHRASE_FILE:-$HOME/.config/cloud-native-lab/backup-passphrase}"
MINIO_IMAGE="${MINIO_IMAGE:-registry.nst.art.br/minio-community:7aac2a2}"

die() { echo "error: $*" >&2; exit 1; }

# shellcheck disable=SC2012 # directory names are UTC timestamps
stamp="${1:-$(ls -1 "$BACKUP_REPO_DIR/minio" | sort | tail -n 1)}"
src="$BACKUP_REPO_DIR/minio/$stamp"
[[ -d "$src" ]] || die "backup not found: $src"

access_key="$(sed -n 's/^ACCESS_KEY=//p' "$CREDENTIALS_FILE")"
secret_key="$(sed -n 's/^SECRET_KEY=//p' "$CREDENTIALS_FILE")"
export MC_HOST_cnlbackup="${MINIO_URL/:\/\//://${access_key}:${secret_key}@}"
unset secret_key

gpg_opts=(--batch --quiet --pinentry-mode loopback --passphrase-file "$PASSPHRASE_FILE")
stage="$(mktemp -d /dev/shm/cnl-minio-restore.XXXXXX)"
container="cnl-minio-restore-test-$$"
# shellcheck disable=SC2329 # invoked by the EXIT trap
cleanup() { docker rm -f "$container" > /dev/null 2>&1 || true; rm -rf "$stage"; }
trap cleanup EXIT

port="$(python3 -c 'import socket;s=socket.socket();s.bind(("127.0.0.1",0));print(s.getsockname()[1])')"
tmp_user="restore$RANDOM"
tmp_pass="$(python3 -c 'import secrets;print(secrets.token_urlsafe(24))')"
docker run -d --name "$container" -p "127.0.0.1:$port:9000" \
  -e MINIO_ROOT_USER="$tmp_user" -e MINIO_ROOT_PASSWORD="$tmp_pass" \
  "$MINIO_IMAGE" server /data > /dev/null
export MC_HOST_cnlrestore="http://$tmp_user:$tmp_pass@127.0.0.1:$port"
for _ in $(seq 1 30); do mc ready cnlrestore > /dev/null 2>&1 && break; sleep 1; done
mc ready cnlrestore > /dev/null 2>&1 || die "temporary MinIO did not start"

# Sorted "key size etag" lines for a bucket.
inventory() {
  mc ls --recursive --json "$1" | python3 -c 'import json,sys
rows=[]
for line in sys.stdin:
    d=json.loads(line)
    if d.get("type")=="file": rows.append("%s %s %s" % (d["key"], d["size"], d.get("etag","")))
print("\n".join(sorted(rows)))'
}

echo "backup: minio/$stamp"
status=0
for bucket in $BUCKETS; do
  file="$src/$bucket.tar.gpg"
  [[ -f "$file" ]] || die "missing $file"

  gpg "${gpg_opts[@]}" --decrypt "$file" | tar -C "$stage" -xf -
  mc mb --quiet "cnlrestore/$bucket" > /dev/null
  mc mirror --quiet "$stage/$bucket" "cnlrestore/$bucket" > /dev/null
  rm -rf "${stage:?}/$bucket"

  restored="$(inventory "cnlrestore/$bucket")"
  production="$(inventory "cnlbackup/$bucket")"
  objects="$(grep -c . <<< "$restored" || true)"
  if [[ "$restored" == "$production" ]]; then
    echo "ok $bucket: $objects objects, keys, sizes and ETags identical to production"
  else
    echo "DIFF $bucket: restored and production differ (objects may have changed since the backup):"
    diff <(echo "$production") <(echo "$restored") | sed 's/^/  /' || true
    status=1
  fi
done
exit "$status"
