#!/bin/sh
# Daily logical backup of the application databases (pg_dump custom format).
# Each dump is verified with pg_restore --list before it replaces the
# temporary file. Dumps older than RETENTION_DAYS are removed.
set -eu

BACKUP_DIR="${BACKUP_DIR:-/backups}"
RETENTION_DAYS="${RETENTION_DAYS:-7}"
DATABASES="${DATABASES:-vocabulary keycloak}"
stamp="$(date -u +%Y%m%dT%H%M%SZ)"

for db in $DATABASES; do
  mkdir -p "$BACKUP_DIR/$db"
  tmp="$BACKUP_DIR/$db/.$db-$stamp.dump.partial"
  out="$BACKUP_DIR/$db/$db-$stamp.dump"

  pg_dump --format=custom --no-password --dbname="$db" --file="$tmp"
  pg_restore --list "$tmp" > /dev/null
  mv "$tmp" "$out"
  echo "ok $db $(wc -c < "$out") bytes -> $out"

  find "$BACKUP_DIR/$db" -name "$db-*.dump" -type f -mtime "+$RETENTION_DAYS" -print -delete
  find "$BACKUP_DIR/$db" -name ".*.partial" -type f -mmin +60 -delete
done
