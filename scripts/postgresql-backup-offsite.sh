#!/usr/bin/env bash
# Off-site, encrypted backup of the application databases.
#
# pg_dump runs inside the PostgreSQL pod and streams straight into gpg on the
# workstation, so the plaintext dump never touches the workstation's disk.
# Each backup is verified: it must decrypt to the same bytes, and pg_restore
# (in a throwaway local Docker container of the same PostgreSQL version)
# must be able to read it.
# The .gpg files are then committed and pushed to the private backup
# repository.
#
# Environment (defaults in brackets):
#   KUBECONFIG_AWS   [~/.kube/cloud-native-lab-aws.yaml]  never the default context
#   DATABASES        [vocabulary keycloak]
#   BACKUP_REPO_DIR  [~/backups/cloud-native-lab-backups]
#   PASSPHRASE_FILE  [~/.config/cloud-native-lab/backup-passphrase]
#   PUSH             [1]  set to 0 to skip git commit/push
set -euo pipefail
umask 077

export KUBECONFIG="${KUBECONFIG_AWS:-$HOME/.kube/cloud-native-lab-aws.yaml}"
DATABASES="${DATABASES:-vocabulary keycloak}"
BACKUP_REPO_DIR="${BACKUP_REPO_DIR:-$HOME/backups/cloud-native-lab-backups}"
PASSPHRASE_FILE="${PASSPHRASE_FILE:-$HOME/.config/cloud-native-lab/backup-passphrase}"
PUSH="${PUSH:-1}"
NAMESPACE=database
POD=postgresql-0
PG_IMAGE="${PG_IMAGE:-postgres:18.6-bookworm}"  # same major version as the server

die() { echo "error: $*" >&2; exit 1; }

[[ -f "$KUBECONFIG" ]] || die "kubeconfig not found: $KUBECONFIG"
[[ -f "$PASSPHRASE_FILE" ]] || die "passphrase file not found: $PASSPHRASE_FILE"
[[ "$(stat -c '%a' "$PASSPHRASE_FILE")" == "600" ]] || die "passphrase file must have mode 600"
[[ -d "$BACKUP_REPO_DIR/.git" ]] || die "backup repository not found: $BACKUP_REPO_DIR"
kubectl get pod -n "$NAMESPACE" "$POD" > /dev/null || die "cannot reach $NAMESPACE/$POD"
docker image inspect "$PG_IMAGE" > /dev/null 2>&1 || docker pull --quiet "$PG_IMAGE" > /dev/null

gpg_opts=(--batch --quiet --pinentry-mode loopback --passphrase-file "$PASSPHRASE_FILE")
stamp="$(date -u +%Y%m%dT%H%M%SZ)"
dest="$BACKUP_REPO_DIR/postgresql/$stamp"
mkdir -p "$dest"

for db in $DATABASES; do
  out="$dest/$db.dump.gpg"
  sumfile="$(mktemp)"

  # Dump in the pod (local socket), hash and encrypt on the fly.
    # shellcheck disable=SC2016 # $POSTGRES_USER and $1 expand inside the pod
  kubectl exec -n "$NAMESPACE" "$POD" -- \
      sh -c 'exec pg_dump --format=custom -U "$POSTGRES_USER" --dbname="$1"' _ "$db" \
    | tee >(sha256sum > "$sumfile") \
    | gpg "${gpg_opts[@]}" --symmetric --cipher-algo AES256 --output "$out"
  # The hash is written by a process substitution: wait until it is there.
  for _ in $(seq 1 50); do [[ -s "$sumfile" ]] && break; sleep 0.2; done
  [[ -s "$sumfile" ]] || die "checksum not computed for $db"

  [[ -s "$out" ]] || die "empty backup for $db"

  # Verify 1: decrypts to the same bytes that pg_dump produced.
  restored_sum="$(gpg "${gpg_opts[@]}" --decrypt "$out" | sha256sum)"
  [[ "$restored_sum" == "$(cat "$sumfile")" ]] || die "checksum mismatch for $db"
  rm -f "$sumfile"

  # Verify 2: pg_restore can read the archive (same major version, locally).
  gpg "${gpg_opts[@]}" --decrypt "$out" \
    | docker run --rm -i --network none "$PG_IMAGE" pg_restore --list > /dev/null \
    || die "pg_restore cannot read the backup of $db"

  echo "encrypted and verified: postgresql/$stamp/$db.dump.gpg ($(stat -c '%s' "$out") bytes)"
done

if [[ "$PUSH" == "1" ]]; then
  git -C "$BACKUP_REPO_DIR" add "postgresql/$stamp"
  git -C "$BACKUP_REPO_DIR" commit --quiet -m "backup: postgresql $stamp"
  git -C "$BACKUP_REPO_DIR" push --quiet
  echo "pushed to $(git -C "$BACKUP_REPO_DIR" remote get-url origin)"
fi
