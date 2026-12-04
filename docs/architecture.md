# Architecture

This document describes the architecture of the **Cloud Native Lab** as it runs today, and where it is going.

The running platform is recorded in [ADR-0012](adr/0012-aws-single-node-k3s-platform.md). The original Oracle Cloud design is kept in the superseded ADRs (0002–0006) for history.

---

# Purpose

Cloud Native Lab is a reproducible platform where infrastructure, configuration and workloads are managed as code, and every significant decision is documented.

It hosts real applications, so every change has to keep them working:

- **Vocabulary** — a language learning app (React frontend, FastAPI backend, Keycloak login) used by a small group of people.
- **Portfolio3d** — a personal website served at the apex domain.

---

# Design Principles

## Infrastructure as Code

Cloud resources are provisioned with Terraform. Console changes are treated as drift and brought back into code.

## Configuration as Code

The operating system is configured with Ansible, so the node can be rebuilt from a clean image.

## Declarative Workloads

Kubernetes resources are Kustomize `base` + `overlays`. Today they are applied with `kubectl`; from v0.3 Argo CD reconciles them from Git.

## Documentation First

Decisions are recorded as ADRs, operations in the [journal](journal.md), and procedures in [guides](guides/).

## Security by Default

Least privilege, TLS everywhere, non-root containers, and no secrets in Git.

## Simplicity

The smallest design that is reliable and reproducible. Complexity is added only when a milestone needs it.

---

# Overview

```mermaid
flowchart TB
    user([Users]) -->|HTTPS 443<br/>HTTP 80 → 301| sg

    subgraph aws["AWS us-east-2 (Terraform)"]
        sg[Security Group<br/>80/443 public · 22/6443 admin only]
        subgraph ec2["EC2 m7i-flex.large · Debian 13 (Ansible)"]
            subgraph k3s["K3s single node"]
                traefik[Traefik ingress<br/>HTTP → HTTPS redirect]
                cm[cert-manager<br/>Let's Encrypt]
                subgraph apps["Applications"]
                    vapp[vocabulary-app]
                    vapi[vocabulary-api]
                    p3d[portfolio3d]
                end
                subgraph platform["Platform services"]
                    kc[Keycloak]
                    pg[(PostgreSQL)]
                    minio[(MinIO S3)]
                    reg[(Image registry)]
                end
            end
            ebs[(40 GiB encrypted gp3<br/>local-path volumes)]
        end
    end

    sg --> traefik
    traefik --> vapp & vapi & p3d & kc & minio & reg
    vapi --> pg & minio
    vapi -.token introspection.-> kc
    kc --> pg
    pg & minio & reg -.-> ebs
    cm -.certificates.-> traefik
```

---

# Cloud and Network

| Item | Value |
|---|---|
| Provider / region | AWS, `us-east-2` (Ohio) |
| VPC | `10.20.0.0/16`, one public subnet, Internet Gateway, no NAT Gateway ([ADR-0007](adr/0007-aws-network-architecture.md)) |
| Firewall | One Security Group ([ADR-0008](adr/0008-aws-security-groups-strategy.md)): 80 and 443 from anywhere; 22 (SSH) and 6443 (Kubernetes API) only from the administrator CIDR |
| DNS | `nst.art.br` and its subdomains point to the instance |

Updating the administrator CIDR is described in [guides/aws/admin-ip-update.md](guides/aws/admin-ip-update.md).

---

# Compute and Operating System

| Item | Value |
|---|---|
| Instance | 1 × `m7i-flex.large` (2 vCPU, 8 GiB) |
| Root volume | 40 GiB gp3, encrypted |
| Instance metadata | IMDSv2 required |
| OS | Debian 13 |
| Configuration | Ansible roles: `common`, `packages`, `users`, `ssh`, `docker`, `k3s` |

Terraform lives in `infrastructure/terraform/environments/aws`; Ansible in `infrastructure/ansible`.

### Resource requests

Requests follow measured usage plus headroom, so the scheduler keeps room for platform services (Argo CD, monitoring). Limits are unchanged and allow bursts, such as Keycloak's start-up.

| Workload | CPU request | Memory request |
|---|---|---|
| PostgreSQL | 100m | 256Mi |
| Keycloak | 100m | 640Mi |
| MinIO | 50m | 384Mi |
| vocabulary-api | 50m | 160Mi |
| Registry | 25m | 64Mi |
| vocabulary-app, portfolio3d | 10m each | 32Mi each |

On 2026-12-03 the node had 545m (27%) of its CPU and 1708Mi (21%) of its memory reserved, including K3s add-ons. Revisit the values with real history once Grafana arrives in v0.5.

---

# Kubernetes Platform

K3s ([ADR-0011](adr/0011-kubernetes-distribution-strategy.md)) runs as a single node with containerd.

| Component | Role |
|---|---|
| Traefik (bundled) | Ingress controller, exposed on the node through K3s ServiceLB |
| cert-manager | Let's Encrypt certificates through the `letsencrypt-prod` ClusterIssuer (HTTP-01) |
| local-path provisioner | Persistent volumes on the node's disk |

## HTTPS Redirect

Traefik redirects every plain HTTP request to HTTPS (`web` → `websecure`, permanent) for all hosts. The setting is a cluster-wide default in `platform/kubernetes/platform/traefik/helmchartconfig.yaml`, a K3s `HelmChartConfig`, so new Ingresses do not need redirect annotations.

cert-manager HTTP-01 challenges keep working: Let's Encrypt follows the redirect to HTTPS, and the solver Ingress is served on both entry points.

---

# Workloads

| Namespace | Workload | Public endpoint |
|---|---|---|
| `database` | PostgreSQL 18 (StatefulSet) | — (internal only) |
| `identity` | Keycloak 26 | `keycloak.nst.art.br` |
| `storage` | MinIO Community (StatefulSet) | `s3.nst.art.br` |
| `registry` | CNCF Distribution registry 3, with authentication: `registry-admin` for the cluster, `ci-push` for CI ([cleanup](guides/registry/cleanup.md), [CI user](guides/registry/ci-push-user.md)) | `registry.nst.art.br` |
| `vocabulary` | `vocabulary-app` (React + Nginx), `vocabulary-api` (FastAPI) | `vocabulary.nst.art.br`, `api.vocabulary.nst.art.br` |
| `portfolio3d` | `portfolio3d` (React + Nginx) | `nst.art.br` |

Application source code lives in separate repositories ([ADR-0010](adr/0010-application-repository-strategy.md)). This repository owns how they are deployed.

Notes:

- MinIO Community's upstream repository was archived in April 2026. The image is built from a pinned source commit; replacing it is a separate decision.
- Images are pulled from the private registry with a per-namespace pull secret.

---

# Manifests

```text
platform/kubernetes/
├── base/          # environment-independent resources
├── overlays/
│   ├── aws/       # Ingresses, ConfigMaps, secret generators for AWS
│   └── local/     # local KVM experiments
└── platform/      # cluster add-ons: cert-manager, Traefik configuration
```

Apply an application with `kubectl apply -k platform/kubernetes/overlays/aws/<app>`, always against the AWS kubeconfig.

---

# Storage and Data Protection

All persistent volumes use local-path on the node's single EBS volume:

| Volume | Size |
|---|---|
| PostgreSQL data | 10 GiB |
| MinIO data | 10 GiB |
| Registry data | 5 GiB |

Longhorn was not adopted: replication adds nothing on a single node. Data protection comes from backups, delivered in v0.1:

- Daily PostgreSQL dumps in the cluster (read-only `backup_user`, 7-day retention), plus encrypted off-site copies (workstation and a private repository), with a scripted restore test. See [the runbook](guides/postgresql/backup-restore.md).
- MinIO buckets copied off-site the same way, encrypted, with a read-only `backup-reader` identity and a scripted restore test ([runbook](guides/minio/backup-restore.md)).
- No EBS snapshots or S3 buckets: the lab adds no AWS cost beyond the running instance.

The Terraform state is local to one working directory and backed up the same way, encrypted ([ADR-0013](adr/0013-local-terraform-state-encrypted-backup.md)).

---

# Security

Current controls:

- Security Group: only 80/443 public; administrative ports restricted to one CIDR.
- Encrypted EBS volume and IMDSv2.
- TLS on every public host, with HTTP redirected to HTTPS.
- Application containers (Vocabulary, Portfolio3d) run as non-root with all Linux capabilities dropped.
- Keycloak for identity: PKCE public clients for the frontends, token introspection by the API.
- Authenticated private registry; MinIO users restricted per bucket.
- Secrets are Kubernetes Secrets created from git-ignored local files; nothing sensitive is committed.

Planned in v0.4: the same container hardening for platform services, Pod Security Admission, default-deny NetworkPolicies, Kyverno admission policies (signed images only), and an AWS access review. Signed images and scanning arrive with CI in v0.2.

---

# Delivery

Today:

1. Work starts from a GitHub issue, on a `feature/*` branch.
2. Pull request to `develop`, then a release pull request to `main`.
3. Images are built and pushed to the private registry; manifests are applied manually.
4. The result is recorded in the journal.

Next: CI in v0.2 and GitOps with Argo CD in v0.3, where merging an image bump pull request becomes the deployment approval. See the [roadmap](roadmap.md).

---

# Observability

Not yet in place beyond `kubectl` and logs. v0.5 adds Prometheus, Alertmanager, Grafana and Loki, plus an external uptime monitor.

---

# Development Environment

- Linux workstation with Git, Terraform, Ansible, kubectl, Docker, jq.
- Local KVM/libvirt virtual machine for K3s experiments (`overlays/local`).
- AWS access through the CLI; Kubernetes access through a dedicated kubeconfig.
