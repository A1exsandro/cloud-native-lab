# Architecture Decisions

This document is the chronological index of the architectural decisions made in the Cloud Native Lab.

Each decision is detailed in an Architecture Decision Record (ADR) under [`adr/`](adr/). ADRs are never rewritten: when a decision changes, a new ADR supersedes or amends the old one, so the history of *why* stays visible.

---

# Decision Log

| ADR | Date | Decision | Why (short) | Status |
|---|---|---|---|---|
| [0001](adr/0001-project-principles.md) | 2026-07-16 | Project principles: IaC first, GitOps, documentation first, security by default | Shared criteria for every later decision | Accepted |
| [0002](adr/0002-terraform-authentication.md) | 2026-07-16 | Terraform authenticates to OCI with the CLI profile | Simplest supported option to start | Superseded by 0012 |
| [0003](adr/0003-network-architecture.md) | 2026-07-16 | Single-VCN modular network on OCI | Simple segmentation within Always Free | Superseded by 0012 |
| [0004](adr/0004-bootstrap-compartment.md) | 2026-07-31 | Bootstrap Terraform layer for OCI compartments | Separate account-level resources from workloads | Superseded by 0012 |
| [0005](adr/0005-nat-gateway-rollout.md) | 2026-07-31 | NAT Gateway disabled by default on OCI | Stay within Always Free limits | Superseded by 0012 |
| [0006](adr/0006-compute-architecture.md) | 2026-11-03 | OCI ARM A1.Flex instance | Largest Always Free shape | Superseded by 0012 |
| [0007](adr/0007-aws-network-architecture.md) | 2026-11-03 | Dedicated AWS VPC, public subnet, no NAT Gateway | Low cost, enough for a single node | Superseded by 0016 |
| [0008](adr/0008-aws-security-groups-strategy.md) | 2026-11-03 | Security Groups as the primary firewall, deny by default | Least privilege; admin ports only from the admin CIDR | Superseded by 0016 |
| [0009](adr/0009-multi-cloud-strategy.md) | 2026-11-03 | Progressive evolution: local → remote → multi-cloud | Learn and validate locally before paying for cloud | Accepted (amended by 0012) |
| [0010](adr/0010-application-repository-strategy.md) | 2026-11-04 | Independent application repositories; manifests live here | Clear ownership between apps and platform | Accepted |
| [0011](adr/0011-kubernetes-distribution-strategy.md) | 2026-11-04 | K3s, single node, Kustomize | Lightweight, production-grade, fits a small node | Accepted (amended by 0012) |
| [0012](adr/0012-aws-single-node-k3s-platform.md) | 2026-11-30 | AWS `us-east-2` single-node K3s is the running platform | OCI capacity unavailable, then no capacity in `sa-east-1`; align docs with reality | Accepted (amended by 0016) |
| [0013](adr/0013-local-terraform-state-encrypted-backup.md) | 2026-11-30 | Local Terraform state with an encrypted off-site backup | Zero additional AWS cost; single operator | Accepted |
| [0014](adr/0014-image-supply-chain.md) | 2026-12-03 | CI pushes with a dedicated `ci-push` user from a protected environment; Trivy, SBOM, cosign keyless | Traceable, signed images at zero cost; revocable CI access | Accepted |
| [0015](adr/0015-tutorial-site.md) | 2026-12-21 | Tutorial site: static Astro + Starlight with React Three Fiber, no backend, separate repository, served at `lab.nst.art.br` | Searchable static pages, 3D only where used, almost nothing to secure or run | Accepted |
| [0016](adr/0016-oci-always-free-arm64-platform.md) | 2026-12-23 | Move the lab to OCI Always Free (São Paulo, A1.Flex 2 OCPU / 12 GB, ARM64); rebuild from a clean state; multi-arch images | AWS Free Plan ended; zero cost; test data only | Accepted |

---

# Decision Status

- **Proposed** — under discussion.
- **Accepted** — in effect.
- **Amended** — still in effect, with details changed by a later ADR.
- **Superseded** — replaced by a later ADR; kept for history.
- **Deprecated** — no longer relevant, with no replacement.

---

# Decision Process

1. Open an issue describing the problem.
2. Evaluate alternatives.
3. Write the ADR (from [`adr/template.md`](adr/template.md)) in the same pull request as the change, or before it.
4. Implement and record the result in the [journal](journal.md).
5. Revisit the decision when its context changes.
