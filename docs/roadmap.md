# Roadmap

The roadmap is organized in milestones. Each milestone is a GitHub milestone, delivered through issues and pull requests, and closed with a GitHub Release.

Progress is tracked on the public [Cloud Native Lab project board](https://github.com/users/A1exsandro/projects/3).

---

# Status

| Milestone | Goal | Status |
|---|---|---|
| v0.0 — Platform baseline | Running AWS K3s platform with real applications | ✅ Done |
| [v0.1 — Foundation](https://github.com/A1exsandro/cloud-native-lab/milestone/1) | Backups, Terraform state safety, accurate docs | ✅ Done ([v0.1.0](https://github.com/A1exsandro/cloud-native-lab/releases/tag/v0.1.0)) |
| [v0.2 — CI](https://github.com/A1exsandro/cloud-native-lab/milestone/2) | Automated validation, scanning and signed images | 🚧 Next |
| [v0.3 — GitOps](https://github.com/A1exsandro/cloud-native-lab/milestone/3) | Argo CD, deployments approved by pull request | ⏳ Planned |
| [v0.4 — Security](https://github.com/A1exsandro/cloud-native-lab/milestone/4) | Pod Security, NetworkPolicies, admission policies | ⏳ Planned |
| [v0.5 — Observability](https://github.com/A1exsandro/cloud-native-lab/milestone/5) | Metrics, logs, dashboards and alerts | ⏳ Planned |

---

# v0.0 — Platform Baseline ✅

Delivered between July and November 2026 (see the [journal](journal.md) and [ADR-0012](adr/0012-aws-single-node-k3s-platform.md)).

- AWS VPC, Security Group and EC2 instance with Terraform; Debian 13 configured with Ansible.
- Single-node K3s with Traefik and cert-manager (Let's Encrypt), HTTP redirected to HTTPS cluster-wide.
- PostgreSQL, Keycloak, MinIO and a private image registry, all in-cluster.
- Applications: Vocabulary (React frontend, FastAPI backend, Keycloak authentication) and the Portfolio3d website.
- Issue-first workflow with ADRs and a technical journal.

---

# v0.1 — Foundation ✅

Make the platform recoverable and the repository trustworthy before automating it.

- Terraform state consolidated in one working directory, with encrypted off-site backups ([ADR-0013](adr/0013-local-terraform-state-encrypted-backup.md)).
- Automated PostgreSQL backups and MinIO bucket copies, encrypted off-site, with tested restores.
- All at zero additional AWS cost: no S3 buckets or EBS snapshots.
- Right-sized CPU requests, to leave room for platform services.
- Documentation aligned with the running platform.

---

# v0.2 — CI

Every change is validated automatically, and every image is scanned and signed.

- GitHub Actions in the application repositories: lint, tests, image build, Trivy scan, SBOM, cosign signature, push to the private registry.
- GitHub Actions in this repository: Kustomize render with kubeconform and kube-linter; Terraform fmt, validate and tflint; Trivy IaC scan; gitleaks.
- Branch protection requiring checks on `main` and `develop`.
- Renovate for dependency and base image updates.

---

# v0.3 — GitOps

The cluster converges to Git, and a pull request is the deployment approval.

- Argo CD managing `platform/kubernetes`, with Keycloak single sign-on.
- Release flow: an application tag builds and signs the image, CI opens an image bump pull request here, merging it deploys, and a smoke test runs after sync.
- Sealed Secrets, so encrypted secrets can live in Git.

---

# v0.4 — Security

Defense in depth inside the cluster and on AWS.

- Pod Security Admission: `restricted` for applications, `baseline` for infrastructure.
- Default-deny NetworkPolicies with explicit allows.
- Kyverno: only signed images from the private registry, no `:latest`, non-root, resource limits.
- AWS review: SSH access, IMDSv2, volume encryption, public exposure of the registry and object storage.

---

# v0.5 — Observability

See problems before users do.

- Trimmed kube-prometheus-stack (Prometheus, Alertmanager, Grafana with Keycloak SSO).
- Loki for logs; Traefik and cert-manager metrics.
- Alerts: certificates, crash loops, disk usage, failed backups.
- External uptime monitoring, which still works when the node is down.

---

# Later

- Multi-node cluster or a second environment.
- External DNS management.
- Disaster recovery drills.
- Cost monitoring.

---

# Guiding Philosophy

Small, verifiable steps. Each milestone leaves the platform working, documented and easier to operate than before.
