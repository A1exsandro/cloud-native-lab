# ADR-0012 — AWS Single-Node K3s as the Running Platform

**Status:** Accepted (amended by [ADR-0016](0016-oci-always-free-arm64-platform.md): the lab moved to OCI Always Free)

**Date:** 2026-11-30

**Supersedes:** ADR-0002, ADR-0003, ADR-0004, ADR-0005, ADR-0006

**Amends:** ADR-0007, ADR-0008, ADR-0009, ADR-0011

---

## 1. Context

The project started with Oracle Cloud Infrastructure (OCI) Always Free as its target (ADR-0002 to ADR-0006). The ARM `VM.Standard.A1.Flex` capacity needed for the cluster was not available, so the OCI plan could not be implemented (issues #2 and #5 were closed as *not planned*).

ADR-0009 introduced AWS as a complementary environment, and ADR-0011 chose K3s with a single-node topology. The first AWS network was created in `sa-east-1` (ADR-0007, ADR-0008). The required instance capacity was not available in `sa-east-1`, so the environment that now runs every workload was built in `us-east-2` (Ohio) instead. Latency from Brazil is higher, but acceptable for the current applications.

The documentation still described OCI, RKE2, MetalLB, Longhorn and Vault as the platform, which no longer matches what runs.

This ADR records the platform that actually runs, so that later decisions (CI, GitOps, security, observability) build on an accurate baseline.

---

## 2. Decision

AWS is the primary and only running cloud environment, with a single-node K3s cluster.

| Area | Decision |
|---|---|
| Cloud | AWS, `us-east-2` (Ohio) |
| Network | Dedicated VPC `10.20.0.0/16`, public subnet, Internet Gateway, no NAT Gateway |
| Firewall | One Security Group: 80/443 public; 22 and 6443 restricted to the administrator CIDR |
| Compute | One EC2 `m7i-flex.large` (2 vCPU, 8 GiB), 40 GiB encrypted gp3, IMDSv2 required |
| Operating system | Debian 13 |
| Provisioning | Terraform (`infrastructure/terraform/environments/aws`) |
| Configuration | Ansible (`infrastructure/ansible`) |
| Kubernetes | K3s, single node, containerd |
| Ingress | Traefik (bundled with K3s), exposed through K3s ServiceLB |
| TLS | cert-manager with Let's Encrypt (HTTP-01); HTTP redirected to HTTPS cluster-wide |
| Storage | K3s local-path provisioner |
| Platform services | PostgreSQL, Keycloak, MinIO, private CNCF Distribution registry, all in-cluster |
| Deployment | Kustomize `base` + `overlays/aws`, applied manually with `kubectl` (GitOps planned) |
| Secrets | Kubernetes Secrets created from git-ignored local files |

Components from the original plan are either **dropped** or **planned for a later milestone**:

| Original component | Status |
|---|---|
| OCI | Dropped (capacity unavailable) |
| RKE2 | Not used; K3s is enough for a single node (ADR-0011) |
| MetalLB | Not needed; K3s ServiceLB exposes Traefik on the node |
| Longhorn | Not used; replication has no value on one node. Data protection comes from backups (v0.1) |
| Argo CD | Planned for v0.3 — GitOps |
| Vault + External Secrets | Replaced by Sealed Secrets in v0.3 |
| Prometheus, Grafana, Loki | Planned for v0.5 — Observability |

---

## 3. Alternatives Considered

### 3.1 Keep waiting for OCI capacity

Rejected. The platform could not progress, and capacity was not predictable.

### 3.2 Multi-node cluster

Rejected for now. It multiplies cost and operational work for a workload of a few users. The repository keeps provisioning, configuration and manifests separate, so adding nodes later stays possible.

### 3.3 Managed Kubernetes (EKS)

Rejected. The EKS control plane fee alone would roughly double the monthly cost, and a managed control plane hides the platform work this project is meant to show.

---

## 4. Consequences

### Positive

- Documentation matches the running system.
- A small, understandable baseline for the next milestones.
- Low cost: a single instance and one volume.

### Negative

- Single point of failure: the node and its volume hold all data. Backups are the first priority (v0.1 - Foundation).
- CPU and memory are limited; requests must be right-sized before adding Argo CD and monitoring.

---

## 5. References

- [Roadmap](../roadmap.md)
- [Architecture](../architecture.md)
- [Journal — 2026-11-05, AWS Ohio deployment](../journal.md)
