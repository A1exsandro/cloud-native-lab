#!/usr/bin/env bash
# Encrypts the AWS Terraform state and tfvars with gpg (AES-256, symmetric)
# and pushes the .gpg files to the private backup repository.
#
# Plaintext never leaves the workstation, and nothing secret is printed.
#
# Environment (defaults in brackets):
#   TF_DIR           [<repo>/infrastructure/terraform/environments/aws]
#   BACKUP_REPO_DIR  [~/backups/cloud-native-lab-backups]
#   PASSPHRASE_FILE  [~/.config/cloud-native-lab/backup-passphrase]
#   PUSH             [1]  set to 0 to skip git commit/push
set -euo pipefail
umask 077

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TF_DIR="${TF_DIR:-$REPO_ROOT/infrastructure/terraform/environments/aws}"
BACKUP_REPO_DIR="${BACKUP_REPO_DIR:-$HOME/backups/cloud-native-lab-backups}"
PASSPHRASE_FILE="${PASSPHRASE_FILE:-$HOME/.config/cloud-native-lab/backup-passphrase}"
PUSH="${PUSH:-1}"
FILES=(terraform.tfstate terraform.tfvars)

die() { echo "error: $*" >&2; exit 1; }

[[ -f "$PASSPHRASE_FILE" ]] || die "passphrase file not found: $PASSPHRASE_FILE"
[[ "$(stat -c '%a' "$PASSPHRASE_FILE")" == "600" ]] || die "passphrase file must have mode 600"
[[ -s "$PASSPHRASE_FILE" ]] || die "passphrase file is empty"
[[ -d "$BACKUP_REPO_DIR/.git" ]] || die "backup repository not found: $BACKUP_REPO_DIR"
for f in "${FILES[@]}"; do
  [[ -f "$TF_DIR/$f" ]] || die "missing $TF_DIR/$f"
done

stamp="$(date -u +%Y%m%dT%H%M%SZ)"
dest="$BACKUP_REPO_DIR/terraform/aws/$stamp"
mkdir -p "$dest"

for f in "${FILES[@]}"; do
  gpg --batch --yes --quiet --pinentry-mode loopback \
      --passphrase-file "$PASSPHRASE_FILE" \
      --symmetric --cipher-algo AES256 \
      --output "$dest/$f.gpg" "$TF_DIR/$f"

  # Verify: the backup must decrypt to exactly the original content.
  original="$(sha256sum < "$TF_DIR/$f")"
  restored="$(gpg --batch --quiet --pinentry-mode loopback \
      --passphrase-file "$PASSPHRASE_FILE" --decrypt "$dest/$f.gpg" | sha256sum)"
  [[ "$original" == "$restored" ]] || die "verification failed for $f"
  echo "encrypted and verified: terraform/aws/$stamp/$f.gpg"
done

if [[ "$PUSH" == "1" ]]; then
  git -C "$BACKUP_REPO_DIR" add "terraform/aws/$stamp"
  git -C "$BACKUP_REPO_DIR" commit --quiet -m "backup: terraform aws state $stamp"
  git -C "$BACKUP_REPO_DIR" push --quiet
  echo "pushed to $(git -C "$BACKUP_REPO_DIR" remote get-url origin)"
fi
