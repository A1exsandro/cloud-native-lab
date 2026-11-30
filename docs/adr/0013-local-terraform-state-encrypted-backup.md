# ADR-0013 — Local Terraform State with an Encrypted Off-site Backup

**Status:** Accepted

**Date:** 2026-11-30

---

## 1. Context

The AWS environment (`infrastructure/terraform/environments/aws`) used a local state that existed only in an older clone of this repository, in one copy, readable by the group (mode `664`). The working clone had the code but no state, so a `plan` there would try to recreate every resource. `admin_cidr` had also drifted after console edits of the Security Group.

The usual fix is a remote backend: an S3 bucket with versioning and locking (DynamoDB, or native S3 locking since Terraform 1.10).

This is a study project with a hard constraint: **no additional AWS cost**, not even a few cents per month. There is also a single operator, and no CI job applies Terraform.

---

## 2. Decision

Keep the state **local**, in one working directory, and back it up **encrypted and off-site** at no cost.

| Item | Decision |
|---|---|
| Working directory | `infrastructure/terraform/environments/aws` in the workspace clone, the only place Terraform runs |
| State and tfvars | Local, git-ignored, mode `600` |
| Backup | `scripts/terraform-state-backup.sh` encrypts both files with `gpg --symmetric` (AES-256) and verifies that each backup decrypts to the original |
| Off-site copy | A **private** GitHub repository holding only `.gpg` files; its `.gitignore` rejects anything else |
| Passphrase | A local file with mode `600`, also kept in a password manager; never in any repository |
| When | After every `apply` and every tfvars change |
| Locking | None; one operator |
| Older clone | Its state files were moved to a local archive; it can no longer apply |

---

## 3. Alternatives Considered

### 3.1 S3 backend (native locking or DynamoDB)

The standard solution. Rejected only because of the zero-cost constraint. It remains the natural choice if the project gets a budget or a second operator.

### 3.2 HCP Terraform (Terraform Cloud) free plan

Remote state and locking without AWS cost. Rejected: it adds an external account and runtime dependency, and free plan terms can change.

### 3.3 Kubernetes or PostgreSQL backend in the cluster

Free, with locking. Rejected: the state of the infrastructure would live inside the infrastructure it describes. Losing the node would lose both.

### 3.4 Encrypted state committed to this public repository

Free and versioned. Rejected: even encrypted, publishing the state is unnecessary exposure.

---

## 4. Consequences

### Positive

- No cost, and no new service to operate.
- Plaintext state never leaves the workstation; the off-site copy is versioned by Git.
- Every backup is verified by decryption.

### Negative

- No locking: two concurrent runs could corrupt the state. Acceptable with one operator.
- The backup is manual (one command); forgetting it leaves the latest change only on the workstation.
- CI (v0.2) cannot run `terraform plan`, because it has no state. CI checks Terraform with `fmt`, `validate`, `tflint` and an IaC scan instead.
- Losing the passphrase makes every backup unrecoverable, so it must be kept in a password manager.

---

## 5. References

- [Runbook: Update the Administrator IP](../guides/aws/admin-ip-update.md)
- Issue #10
