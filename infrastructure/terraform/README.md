# Terraform

| Path | Status | Purpose |
|---|---|---|
| `environments/aws` | **Live** | The AWS `us-east-2` node, VPC and security group ([ADR-0012](../../docs/adr/0012-aws-single-node-k3s-platform.md)). State is local, with encrypted off-site backups ([ADR-0013](../../docs/adr/0013-local-terraform-state-encrypted-backup.md)). |
| `bootstrap/compartment`, `environments/always-free`, `modules/` | Archived | Earlier Oracle Cloud work (ADRs 0002–0006), kept for history. Not applied. |

## Checks

`scripts/validate-terraform.sh` runs locally and in CI (`.github/workflows/terraform.yml`) on a copy of the repository files, without cloud credentials and without touching local state:

- `terraform fmt -check` on this whole tree.
- `terraform init -backend=false` and `terraform validate` on `environments/aws`.
- tflint with the AWS ruleset ([`.tflint.hcl`](../../.tflint.hcl)) on `environments/aws`.
- Trivy misconfiguration scan on `environments/aws`; HIGH and CRITICAL findings fail. Accepted exceptions, each with a statement, are in [`.trivyignore.yaml`](../../.trivyignore.yaml).

Run it before `terraform plan`:

```bash
./scripts/validate-terraform.sh
```

## Working with the AWS stack

See the runbooks in [`docs/guides/aws`](../../docs/guides/aws) and the state backup script `scripts/terraform-state-backup.sh`.
