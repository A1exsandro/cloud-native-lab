#!/usr/bin/env bash
# Restore test for the encrypted off-site PostgreSQL backups.
#
# Restores each backup into a throwaway local PostgreSQL container (no
# network, deleted at the end) and compares the row count of every table
# with production. Nothing is written to production, and the plaintext dump
# only exists inside the pipe and the temporary container.
#
# Usage: scripts/postgresql-restore-test.sh [<backup timestamp>]   (default: latest)
#
# Environment (defaults in brackets):
#   KUBECONFIG_AWS   [~/.kube/cloud-native-lab-aws.yaml]
#   DATABASES        [vocabulary keycloak]
#   BACKUP_REPO_DIR  [~/backups/cloud-native-lab-backups]
#   PASSPHRASE_FILE  [~/.config/cloud-native-lab/backup-passphrase]
set -euo pipefail
umask 077

export KUBECONFIG="${KUBECONFIG_AWS:-$HOME/.kube/cloud-native-lab-aws.yaml}"
DATABASES="${DATABASES:-vocabulary keycloak}"
BACKUP_REPO_DIR="${BACKUP_REPO_DIR:-$HOME/backups/cloud-native-lab-backups}"
PASSPHRASE_FILE="${PASSPHRASE_FILE:-$HOME/.config/cloud-native-lab/backup-passphrase}"
PG_IMAGE="${PG_IMAGE:-postgres:18.6-bookworm}"
NAMESPACE=database
POD=postgresql-0

die() { echo "error: $*" >&2; exit 1; }

# shellcheck disable=SC2012 # directory names are UTC timestamps
stamp="${1:-$(ls -1 "$BACKUP_REPO_DIR/postgresql" | sort | tail -n 1)}"
src="$BACKUP_REPO_DIR/postgresql/$stamp"
[[ -d "$src" ]] || die "backup not found: $src"
gpg_opts=(--batch --quiet --pinentry-mode loopback --passphrase-file "$PASSPHRASE_FILE")

# Exact row count of every table, as "schema.table|count".
COUNT_SQL="select table_schema || '.' || table_name,
  (xpath('/row/c/text()', query_to_xml(format('select count(*) as c from %I.%I',
     table_schema, table_name), false, true, '')))[1]::text::bigint
from information_schema.tables
where table_type = 'BASE TABLE' and table_schema not in ('pg_catalog', 'information_schema')
order by 1;"

container="cnl-restore-test-$$"
# shellcheck disable=SC2329 # invoked by the EXIT trap
cleanup() { docker rm -f "$container" > /dev/null 2>&1 || true; }
trap cleanup EXIT

docker run -d --name "$container" --network none \
  -e POSTGRES_HOST_AUTH_METHOD=trust "$PG_IMAGE" > /dev/null
for _ in $(seq 1 30); do
  docker exec "$container" pg_isready -U postgres -q && break
  sleep 1
done
docker exec "$container" pg_isready -U postgres -q || die "temporary PostgreSQL did not start"

echo "backup: postgresql/$stamp"
status=0
for db in $DATABASES; do
  file="$src/$db.dump.gpg"
  [[ -f "$file" ]] || die "missing $file"

  docker exec "$container" createdb -U postgres "$db"
  gpg "${gpg_opts[@]}" --decrypt "$file" \
    | docker exec -i "$container" pg_restore -U postgres --dbname="$db" \
        --no-owner --no-privileges --exit-on-error

  restored="$(docker exec "$container" psql -U postgres -d "$db" -Atc "$COUNT_SQL")"
    # shellcheck disable=SC2016 # $POSTGRES_USER, $1 and $2 expand inside the pod
  production="$(kubectl exec -n "$NAMESPACE" "$POD" -- \
    sh -c 'exec psql -U "$POSTGRES_USER" -d "$1" -Atc "$2"' _ "$db" "$COUNT_SQL")"

  tables="$(wc -l <<< "$restored")"
  rows="$(awk -F'|' '{s+=$2} END {print s+0}' <<< "$restored")"
  if [[ "$restored" == "$production" ]]; then
    echo "ok $db: $tables tables, $rows rows, identical to production"
  else
    echo "DIFF $db: restored and production counts differ (data may have changed since the backup):"
    diff <(echo "$production") <(echo "$restored") | sed 's/^/  /' || true
    status=1
  fi
done
exit "$status"
