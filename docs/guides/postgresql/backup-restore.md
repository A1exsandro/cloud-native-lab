# Runbook: PostgreSQL Backup and Restore

PostgreSQL holds the `vocabulary` (application) and `keycloak` (identity) databases. Both are backed up in two layers, at zero additional AWS cost ([ADR-0013](../../adr/0013-local-terraform-state-encrypted-backup.md) explains the constraint).

| Layer | Where | When | Protects against |
|---|---|---|---|
| In-cluster dumps | PVC `database/postgresql-backups` (1 GiB, local-path) | Daily 03:00 (America/Cuiaba), kept 7 days | Human error, bad migrations |
| Off-site encrypted copies | Workstation + private repository `cloud-native-lab-backups` | On demand (one command) | Losing the node or its disk |

Never print passwords or dump contents. Plaintext dumps never leave the cluster or the pipe: off-site copies are encrypted with `gpg` (AES-256) before they touch the workstation's disk.

---

## 1. In-cluster Backups

Manifests: `platform/kubernetes/base/postgresql-backup` and `overlays/aws/postgresql-backup`. They are separate from `base/postgresql`, so applying them never touches the PostgreSQL StatefulSet or its credentials.

- `CronJob/postgresql-backup` runs `pg_dump --format=custom` for each database, checks the archive with `pg_restore --list`, and deletes dumps older than 7 days.
- It connects as **`backup_user`**, a read-only role (`pg_read_all_data`, no superuser). Its password is in `Secret/postgresql-backup-credentials`, generated from the git-ignored file `overlays/aws/postgresql-backup/secrets/backup-password`.
- The job runs as non-root (UID 999), with a read-only root filesystem and all capabilities dropped.

Apply or update:

```bash
kubectl-aws apply -k platform/kubernetes/overlays/aws/postgresql-backup
```

Run a backup now and read its result:

```bash
kubectl-aws create job -n database --from=cronjob/postgresql-backup postgresql-backup-manual-$(date +%s)
kubectl-aws get jobs -n database
kubectl-aws logs -n database job/<job-name>
```

A successful run prints one `ok <database> <bytes> bytes -> <file>` line per database. Failed jobs stay listed (`failedJobsHistoryLimit: 3`) until alerting arrives in v0.5.

### Recreate `backup_user`

Only needed after rebuilding PostgreSQL. Generate a new password file (mode 600) in `overlays/aws/postgresql-backup/secrets/backup-password`, then, as the admin inside the pod, create the role with `LOGIN`, the password from that file and `GRANT pg_read_all_data TO backup_user`. Send the SQL through standard input, never as a command-line argument, and re-apply the overlay so the Secret matches.

---

## 2. Off-site Encrypted Copies

Requirements on the workstation: `kubectl`, `gpg`, Docker, the AWS kubeconfig, the backup repository clone at `~/backups/cloud-native-lab-backups`, and the passphrase file `~/.config/cloud-native-lab/backup-passphrase` (mode 600, also kept in a password manager).

```bash
./scripts/postgresql-backup-offsite.sh
```

For each database it:

1. Streams `pg_dump` from the pod straight into `gpg`, writing `postgresql/<UTC timestamp>/<database>.dump.gpg`.
2. Verifies that the file decrypts to the same bytes `pg_dump` produced.
3. Verifies that `pg_restore --list` (PostgreSQL 18, in a throwaway local container with no network) reads it.
4. Commits and pushes the `.gpg` files to the private repository.

Run it at least weekly, and always before a database migration or a risky change.

---

## 3. Restore Test

```bash
./scripts/postgresql-restore-test.sh            # latest off-site backup
./scripts/postgresql-restore-test.sh <timestamp>
```

It restores every database into a temporary local PostgreSQL container (no network, removed at the end) and compares the exact row count of every table with production. It writes nothing to production. A `DIFF` result can be legitimate if data changed after the backup; investigate the tables it lists.

Run it after changing the backup scripts and at least once a month.

---

## 4. Restore into Production

Restoring overwrites live data. Get explicit approval first, and take a fresh off-site backup of the current state before starting.

1. Stop the writers: scale `vocabulary/vocabulary-api` (and `identity/keycloak` for the Keycloak database) to 0.
2. Choose the dump: an in-cluster file under `/backups/<database>/` or an off-site `.gpg` file.
3. Restore with the admin role inside the PostgreSQL pod, piping the decrypted dump through standard input:

   ```bash
   gpg --decrypt ~/backups/cloud-native-lab-backups/postgresql/<timestamp>/vocabulary.dump.gpg \
     | kubectl-aws exec -i -n database postgresql-0 -- \
         sh -c 'pg_restore -U "$POSTGRES_USER" --dbname=vocabulary --clean --if-exists --exit-on-error'
   ```

   For large dumps, `kubectl exec` with standard input can drop the connection. Copy the encrypted file to the node instead, or restore from the in-cluster PVC with a one-off pod that mounts `postgresql-backups`.

4. Scale the applications back up and check them (`/docs` of the API, a login through Keycloak).
5. Record the restore in the journal.

---

## 5. MinIO Objects

Not covered yet. On 2026-12-03 the buckets held about 3 MB (`vocabulary-audio`: 44 objects, `vocabulary-images`: 10 objects), small enough for the same encrypted off-site approach. Tracked as a follow-up.
