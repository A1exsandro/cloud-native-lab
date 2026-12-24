# Cloud Native Lab

> A production-like Cloud Native platform on AWS, built with Infrastructure as Code and Kubernetes, running real applications, with every decision documented.

![Status](https://img.shields.io/badge/status-active-brightgreen)
![Milestone](https://img.shields.io/badge/milestone-v0.2%20CI-blue)
![AWS](https://img.shields.io/badge/cloud-AWS-FF9900)
![Terraform](https://img.shields.io/badge/IaC-Terraform-623CE4)
![Ansible](https://img.shields.io/badge/config-Ansible-EE0000)
![Kubernetes](https://img.shields.io/badge/Kubernetes-K3s-326CE5)
![License](https://img.shields.io/badge/license-MIT-blue)

---

## 📖 Overview

Cloud Native Lab is a personal Platform Engineering project. It is not a demo cluster: it hosts applications that people use, so every change has to be safe, reproducible and reversible.

- **Infrastructure** on AWS, provisioned with Terraform and configured with Ansible.
- **Kubernetes** (K3s) with Traefik, automatic TLS from Let's Encrypt, and in-cluster platform services.
- **Applications** deployed with Kustomize from this repository, while their source code lives in separate repositories.
- **Decisions** recorded as ADRs, **operations** recorded in a technical journal, and **work** tracked as issues on a public board.

### Running applications

| Application | What it is | URL |
|---|---|---|
| Vocabulary | Language learning app: React frontend, FastAPI backend, Keycloak login, AI-generated content, audio and images on S3 | [vocabulary.nst.art.br](https://vocabulary.nst.art.br) |
| Portfolio3d | Personal website with Three.js | [nst.art.br](https://nst.art.br) |

---

## 🏛️ Architecture

```mermaid
flowchart LR
    user([Users]) -->|HTTPS| traefik

    subgraph aws["AWS us-east-2 · Terraform"]
        subgraph node["EC2 · Debian 13 · Ansible"]
            subgraph k3s["K3s"]
                traefik[Traefik<br/>HTTP → HTTPS]
                cm[cert-manager<br/>Let's Encrypt]
                subgraph apps[Applications]
                    vocab[Vocabulary<br/>app + API]
                    p3d[Portfolio3d]
                end
                subgraph svc[Platform services]
                    kc[Keycloak]
                    pg[(PostgreSQL)]
                    minio[(MinIO S3)]
                    reg[(Private registry)]
                end
            end
        end
    end

    traefik --> apps
    traefik --> kc & minio & reg
    vocab --> pg & minio & kc
    kc --> pg
    cm -.TLS.-> traefik
```

Details: [docs/architecture.md](docs/architecture.md).

---

## 🏗️ Technology Stack

| Category | Today | Next |
|---|---|---|
| Cloud | AWS (`us-east-2`): VPC, Security Group, EC2, encrypted EBS | Zero additional AWS cost by design |
| Infrastructure as Code | Terraform, local state with encrypted off-site backup | Terraform checks in CI (v0.2) |
| Configuration | Ansible, Debian 13 | |
| Kubernetes | K3s (single node), containerd, Kustomize | Argo CD GitOps (v0.3) |
| Ingress and TLS | Traefik, cert-manager, Let's Encrypt, cluster-wide HTTPS redirect | |
| Identity | Keycloak (OIDC, PKCE) | SSO for platform tools (v0.3) |
| Data | PostgreSQL, MinIO (S3), daily dumps and encrypted off-site backups with tested restores | |
| Supply chain | Private image registry, non-root application images | Trivy, SBOM, cosign signatures (v0.2); Kyverno (v0.4) |
| Secrets | Kubernetes Secrets from git-ignored files | Sealed Secrets (v0.3) |
| Security | Least-privilege Security Group, IMDSv2 | Pod Security, NetworkPolicies (v0.4) |
| Observability | `kubectl`, logs | Prometheus, Grafana, Loki, alerts (v0.5) |

---

## 🧭 Decision Log

Every significant choice is an [Architecture Decision Record](docs/adr/). ADRs are never rewritten: changes are recorded as new ADRs that supersede or amend old ones.

| ADR | Decision | Status |
|---|---|---|
| [0001](docs/adr/0001-project-principles.md) | Project principles | Accepted |
| [0002–0006](docs/decisions.md) | Oracle Cloud Always Free design | Superseded (capacity unavailable) |
| [0007](docs/adr/0007-aws-network-architecture.md) | AWS VPC without NAT Gateway | Superseded by 0016 |
| [0008](docs/adr/0008-aws-security-groups-strategy.md) | Security Groups, deny by default | Superseded by 0016 |
| [0009](docs/adr/0009-multi-cloud-strategy.md) | Progressive local → cloud evolution | Accepted (amended) |
| [0010](docs/adr/0010-application-repository-strategy.md) | Separate application repositories | Accepted |
| [0011](docs/adr/0011-kubernetes-distribution-strategy.md) | K3s single node | Accepted |
| [0012](docs/adr/0012-aws-single-node-k3s-platform.md) | AWS single-node K3s as the running platform | Accepted (amended by 0016) |
| [0013](docs/adr/0013-local-terraform-state-encrypted-backup.md) | Local Terraform state with encrypted off-site backup (zero cost) | Accepted |
| [0014](docs/adr/0014-image-supply-chain.md) | Image supply chain: `ci-push` user, Trivy, SBOM, cosign keyless | Accepted |
| [0015](docs/adr/0015-tutorial-site.md) | Tutorial site: static Astro + Starlight at `lab.nst.art.br` | Accepted |
| [0016](docs/adr/0016-oci-always-free-arm64-platform.md) | Move the lab from AWS to OCI Always Free (ARM64) | Accepted |

Full log with dates and reasons: [docs/decisions.md](docs/decisions.md).

---

## 🚀 Roadmap

| Milestone | Goal | Status |
|---|---|---|
| v0.0 Platform baseline | AWS + K3s + real applications | ✅ |
| [v0.1 Foundation](https://github.com/A1exsandro/cloud-native-lab/milestone/1) | Backups, Terraform state safety, accurate docs | ✅ |
| [v0.2 CI](https://github.com/A1exsandro/cloud-native-lab/milestone/2) | Tests, scanning, signed images | 🚧 |
| [v0.3 GitOps](https://github.com/A1exsandro/cloud-native-lab/milestone/3) | Argo CD, deployments approved by pull request | ⏳ |
| [v0.4 Security](https://github.com/A1exsandro/cloud-native-lab/milestone/4) | Pod Security, NetworkPolicies, Kyverno | ⏳ |
| [v0.5 Observability](https://github.com/A1exsandro/cloud-native-lab/milestone/5) | Prometheus, Grafana, Loki, alerts | ⏳ |

Details: [docs/roadmap.md](docs/roadmap.md) · Board: [Cloud Native Lab project](https://github.com/users/A1exsandro/projects/3)

---

## 🔁 How Work Happens

1. **Issue** — every change starts as a GitHub issue, with context, tasks and acceptance criteria.
2. **Branch and PR** — `feature/<issue>-<slug>` → `develop` → release PR to `main`, with Conventional Commits.
3. **ADR** — written when a decision has alternatives worth explaining.
4. **Journal** — what was done, how it was validated, and how to roll it back: [docs/journal.md](docs/journal.md).

---

## 📂 Repository Structure

```text
.
├── infrastructure/
│   ├── terraform/        # AWS environment, modules, earlier OCI work
│   └── ansible/          # host configuration and K3s installation
├── platform/
│   └── kubernetes/
│       ├── base/         # workloads, environment-independent
│       ├── overlays/     # aws (production) and local (KVM experiments)
│       └── platform/     # cluster add-ons: cert-manager, Traefik
├── docs/                 # architecture, roadmap, ADRs, journal, guides
├── applications/         # notes on the application repositories
├── automation/           # CI/CD (v0.2)
├── diagrams/ · assets/ · scripts/ · tests/
```

---

## 📚 Documentation

- [Architecture](docs/architecture.md)
- [Roadmap](docs/roadmap.md)
- [Decisions](docs/decisions.md) and [ADRs](docs/adr/)
- [Journal](docs/journal.md)
- [Guides and runbooks](docs/guides/)
- [Conventions](docs/conventions.md)

---

## 🤝 Contributing

This is a personal project, but suggestions and discussions are welcome. Please read [CONTRIBUTING.md](CONTRIBUTING.md) before opening an issue or pull request.

---

## 📜 License

MIT — see [LICENSE](LICENSE).
