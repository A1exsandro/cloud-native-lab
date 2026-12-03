# Runbook: MinIO Backup and Restore

MinIO (`storage` namespace) holds the Vocabulary media in two buckets, `vocabulary-audio` and `vocabulary-images`. They are backed up as encrypted archives in the private repository `cloud-native-lab-backups`, at zero additional AWS cost, the same way as the databases ([PostgreSQL runbook](../postgresql/backup-restore.md)).

On 2026-12-03 the buckets held 54 objects, about 2.7 MB.

Never print MinIO credentials. Plaintext objects only exist in a RAM-backed directory (`/dev/shm`) during a run and are removed at the end.

---

## 1. Read-only Backup Identity

| Item | Value |
|---|---|
| User | `backup-reader` |
| Policy | `backup-readonly`: `s3:ListBucket`, `s3:GetBucketLocation` and `s3:GetObject` on the two buckets only ([policy file](../../../platform/kubernetes/overlays/aws/minio/policies/backup-readonly.json)) |
| Credentials | `~/.config/cloud-native-lab/minio-backup-reader`, mode 600, lines `ACCESS_KEY=` and `SECRET_KEY=` |
| Endpoint | `https://s3.nst.art.br` |

A write through this identity is refused with *Insufficient permissions*.

### Recreate it

Use the root credentials from the in-cluster Secret without printing them, by exporting an `mc` alias in the environment of the current shell only:

```bash
k() { kubectl --kubeconfig ~/.kube/cloud-native-lab-aws.yaml "$@"; }
u=$(k get secret minio-credentials -n storage -o jsonpath='{.data.MINIO_ROOT_USER}' | base64 -d)
p=$(k get secret minio-credentials -n storage -o jsonpath='{.data.MINIO_ROOT_PASSWORD}' | base64 -d)
export MC_HOST_cnlroot="https://$u:$p@s3.nst.art.br"; unset u p

mc admin policy create cnlroot backup-readonly platform/kubernetes/overlays/aws/minio/policies/backup-readonly.json
mc admin user add cnlroot backup-reader "<secret from the credentials file>"
mc admin policy attach cnlroot backup-readonly --user backup-reader
unset MC_HOST_cnlroot
```

Do not use the `mc` aliases saved in `~/.mc/config.json` for this: some point to `127.0.0.1:9000` or to other environments.

---

## 2. Off-site Backup

Requirements: `mc`, `gpg`, the backup repository clone at `~/backups/cloud-native-lab-backups`, the passphrase file and the credentials file above.

```bash
./scripts/minio-backup-offsite.sh
```

For each bucket it:

1. Lists the bucket (object count and bytes) and refuses buckets above 100 MiB.
2. Mirrors the objects into `/dev/shm` and checks the count and bytes against the listing.
3. Packs them with `tar`, encrypts with `gpg` (AES-256) into `minio/<UTC timestamp>/<bucket>.tar.gpg`, and checks that the archive decrypts and lists the same number of files.
4. Commits and pushes to the private repository.

Run it together with the PostgreSQL off-site backup: at least weekly, and before risky changes.

When the buckets approach 100 MiB, revisit this approach: the backup repository is not meant for large binaries.

---

## 3. Restore Test

```bash
./scripts/minio-restore-test.sh            # latest backup
./scripts/minio-restore-test.sh <timestamp>
```

It starts a throwaway MinIO container from the same image the cluster runs (`registry.nst.art.br/minio-community:7aac2a2`, bound to `127.0.0.1`, random credentials), restores both buckets into it, and compares every object's key, size and ETag (MD5) with production. It writes nothing to production and removes the container at the end.

---

## 4. Restore into Production

Restoring overwrites objects that users see. Get explicit approval first, and take a fresh backup before starting.

1. Decrypt the archive into a RAM-backed directory:

   ```bash
   d=$(mktemp -d /dev/shm/minio-restore.XXXXXX)
   gpg --decrypt ~/backups/cloud-native-lab-backups/minio/<timestamp>/vocabulary-audio.tar.gpg | tar -C "$d" -xf -
   ```

2. Upload with an identity that can write to the bucket (the root alias from section 1, or the API user), without `--remove`, so objects created after the backup are kept:

   ```bash
   mc mirror "$d/vocabulary-audio" cnlroot/vocabulary-audio
   rm -rf "$d"; unset MC_HOST_cnlroot
   ```

3. Check the application (audio playback and images in Vocabulary) and record the restore in the journal.
