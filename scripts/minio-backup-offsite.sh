#!/usr/bin/env bash
# Off-site, encrypted backup of the MinIO buckets used by Vocabulary.
#
# Objects are mirrored with a read-only identity (backup-reader, policy
# backup-readonly) into a RAM-backed temporary directory (/dev/shm), packed
# with tar and encrypted with gpg (AES-256). The plaintext objects never touch
# the workstation's disk and are removed on exit. Each archive is verified
# against the bucket listing (object count and bytes) before it is pushed to
# the private backup repository.
#
# Environment (defaults in brackets):
#   MINIO_URL        [https://s3.nst.art.br]
#   BUCKETS          [vocabulary-audio vocabulary-images]
#   CREDENTIALS_FILE [~/.config/cloud-native-lab/minio-backup-reader]  ACCESS_KEY= / SECRET_KEY= lines, mode 600
#   BACKUP_REPO_DIR  [~/backups/cloud-native-lab-backups]
#   PASSPHRASE_FILE  [~/.config/cloud-native-lab/backup-passphrase]
#   MAX_BYTES        [104857600]  refuse above 100 MiB: the repository is not for large binaries
#   PUSH             [1]  set to 0 to skip git commit/push
set -euo pipefail
umask 077

MINIO_URL="${MINIO_URL:-https://s3.nst.art.br}"
BUCKETS="${BUCKETS:-vocabulary-audio vocabulary-images}"
CREDENTIALS_FILE="${CREDENTIALS_FILE:-$HOME/.config/cloud-native-lab/minio-backup-reader}"
BACKUP_REPO_DIR="${BACKUP_REPO_DIR:-$HOME/backups/cloud-native-lab-backups}"
PASSPHRASE_FILE="${PASSPHRASE_FILE:-$HOME/.config/cloud-native-lab/backup-passphrase}"
MAX_BYTES="${MAX_BYTES:-104857600}"
PUSH="${PUSH:-1}"

die() { echo "error: $*" >&2; exit 1; }

command -v mc > /dev/null || die "mc (MinIO client) is required"
for f in "$CREDENTIALS_FILE" "$PASSPHRASE_FILE"; do
  [[ -f "$f" ]] || die "not found: $f"
  [[ "$(stat -c '%a' "$f")" == "600" ]] || die "$f must have mode 600"
done
[[ -d "$BACKUP_REPO_DIR/.git" ]] || die "backup repository not found: $BACKUP_REPO_DIR"
[[ -d /dev/shm && -w /dev/shm ]] || die "/dev/shm is required (RAM-backed staging)"

access_key="$(sed -n 's/^ACCESS_KEY=//p' "$CREDENTIALS_FILE")"
secret_key="$(sed -n 's/^SECRET_KEY=//p' "$CREDENTIALS_FILE")"
[[ -n "$access_key" && -n "$secret_key" ]] || die "ACCESS_KEY/SECRET_KEY missing in $CREDENTIALS_FILE"
# mc reads the alias from the environment; nothing is written to ~/.mc.
export MC_HOST_cnlbackup="${MINIO_URL/:\/\//://${access_key}:${secret_key}@}"
unset secret_key

gpg_opts=(--batch --quiet --pinentry-mode loopback --passphrase-file "$PASSPHRASE_FILE")
stage="$(mktemp -d /dev/shm/cnl-minio-backup.XXXXXX)"
trap 'rm -rf "$stage"' EXIT

stamp="$(date -u +%Y%m%dT%H%M%SZ)"
dest="$BACKUP_REPO_DIR/minio/$stamp"
mkdir -p "$dest"

# "<count> <bytes>" of a bucket, from the server listing.
remote_stats() {
  mc ls --recursive --json "cnlbackup/$1" \
    | python3 -c 'import json,sys
n=b=0
for line in sys.stdin:
    d=json.loads(line)
    if d.get("status")!="success": sys.exit("listing error")
    if d.get("type")=="file": n+=1; b+=d.get("size",0)
print(n,b)'
}

for bucket in $BUCKETS; do
  read -r count bytes < <(remote_stats "$bucket")
  (( bytes <= MAX_BYTES )) || die "$bucket has $bytes bytes, above MAX_BYTES ($MAX_BYTES)"

  mc mirror --quiet --preserve "cnlbackup/$bucket" "$stage/$bucket" > /dev/null

  local_count="$(find "$stage/$bucket" -type f | wc -l)"
  local_bytes="$(find "$stage/$bucket" -type f -printf '%s\n' | awk '{s+=$1} END {print s+0}')"
  [[ "$local_count" == "$count" && "$local_bytes" == "$bytes" ]] \
    || die "$bucket: mirrored $local_count objects/$local_bytes bytes, server lists $count/$bytes"

  out="$dest/$bucket.tar.gpg"
  tar -C "$stage" -cf - "$bucket" \
    | gpg "${gpg_opts[@]}" --symmetric --cipher-algo AES256 --output "$out"

  # Verify: the archive decrypts and lists the same number of files.
  archived="$(gpg "${gpg_opts[@]}" --decrypt "$out" | tar -tf - | grep -vc '/$' || true)"
  [[ "$archived" == "$count" ]] || die "$bucket: archive lists $archived files, expected $count"

  rm -rf "${stage:?}/$bucket"
  echo "encrypted and verified: minio/$stamp/$bucket.tar.gpg ($count objects, $bytes bytes)"
done

if [[ "$PUSH" == "1" ]]; then
  git -C "$BACKUP_REPO_DIR" add "minio/$stamp"
  git -C "$BACKUP_REPO_DIR" commit --quiet -m "backup: minio $stamp"
  git -C "$BACKUP_REPO_DIR" push --quiet
  echo "pushed to $(git -C "$BACKUP_REPO_DIR" remote get-url origin)"
fi
