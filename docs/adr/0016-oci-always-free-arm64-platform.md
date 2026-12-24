# ADR-0016 — Move the Lab from AWS to OCI Always Free (ARM64)

**Status:** Accepted

**Date:** 2026-12-23

**Supersedes:** ADR-0007, ADR-0008

**Amends:** ADR-0012 (cloud, network, firewall, compute and operating system)

---

## 1. Context

The platform ran on one AWS EC2 instance in `us-east-2` (ADR-0012), paid by AWS Free Plan credits. In December 2026 the credits ran out and AWS closed the Free Plan account. Every public endpoint went down, and the API credentials stopped working.

AWS keeps the stopped resources only until **2027-03-23**, and only if the account is upgraded to a paid plan. Staying on AWS would cost about US$ 70–80 per month, which breaks the zero-cost rule of this study project.

Oracle Cloud Infrastructure (OCI) Always Free was the original target of the project (ADR-0002 to ADR-0006). It was dropped because no `VM.Standard.A1.Flex` capacity was available. On 2026-12-24 (UTC) the capacity was available, and an A1 instance was created in the home region.

The data on AWS has no value to keep: the users were test accounts, created only for study.

---

## 2. Decision

Move the whole lab to OCI Always Free and rebuild it from a clean state.

| Area | Decision |
|---|---|
| Cloud | OCI Always Free, home region Brazil East (São Paulo, `sa-saopaulo-1`) |
| Account | Pay As You Go, used only for Always Free resources, with a US$ 1 monthly budget alert |
| Network | Existing VCN `cloud-native-lab-always-free-vcn` with its public subnet (ADR-0003) |
| Firewall | VCN security list: 80/443 public; 22 and 6443 only from the administrator CIDR. Host iptables also allow 80/443 |
| Compute | One `VM.Standard.A1.Flex`, 2 OCPU and 12 GB (the Always Free A1 allowance), **ARM64** |
| Public IP | Ephemeral; it survives stop and start and is lost only on termination |
| Operating system | Ubuntu 24.04 (OCI platform image) |
| Storage | Boot volume with local-path; all volumes together stay within 200 GB |
| Kubernetes | Unchanged: K3s single node, Traefik, cert-manager, local-path (ADR-0011, ADR-0012) |
| DNS | Cloudflare, records "DNS only" (no proxy) |
| Data | No restore from AWS: new PostgreSQL database, new Keycloak realm with test users, empty MinIO buckets |
| Images | Every image built by this project must be multi-arch (`linux/amd64` and `linux/arm64`) |

The AWS account is **not** upgraded. Its resources are deleted by AWS after 2027-03-23 at no cost.

---

## 3. Alternatives Considered

### 3.1 Upgrade the AWS account and keep the instance

Rejected. About US$ 70–80 per month for a study lab with test users.

### 3.2 Upgrade AWS for one day to copy the data, then delete everything

Rejected. It costs a little (about US$ 1–3), and the data has no value: the users were fake.

### 3.3 A cheaper paid VPS

Rejected. Any monthly cost breaks the zero-cost rule, and OCI Always Free gives more memory (12 GB instead of 8 GB).

### 3.4 Stay on an OCI Free Tier account without Pay As You Go

Rejected. Always Free resources are the same, but Oracle can reclaim idle instances on free accounts. Pay As You Go removes that risk; the budget alert and the "Always Free only" rule protect against charges.

---

## 4. Consequences

### Positive

- Zero monthly cost, with more memory than before (12 GB).
- Lower latency from Brazil (São Paulo instead of Ohio).
- The original OCI plan of the project becomes the running platform.

### Negative

- **ARM64:** our images were built only for amd64. The release workflows must build multi-arch images, and the `minio-community` image must be built again for arm64 from the same pinned commit.
- The private registry lived on the AWS volume, so every image must be released and pushed again.
- All data is lost (accepted: test data only).
- A Pay As You Go account can be charged by mistake. Only resources with the "Always Free-eligible" label may be created, and Cost Analysis must be checked.
- AWS-specific parts must be renamed or retired: the `aws` overlay, the `kubectl-aws` alias, the AWS Terraform environment and the admin IP script.
- The instance was created in the console, so it must be imported into Terraform.

---

## 5. Implementation

- #86 Harden the A1 server
- #87 Install K3s on OCI ARM64
- #88 Build `minio-community` for arm64
- #89 Deploy registry, PostgreSQL, Keycloak and MinIO
- #90 Deploy the applications
- #91 Rename and clean up, update the docs, import into Terraform
- Multi-arch CI: A1exsandro/vocabulary-api#38, A1exsandro/my-vocabulary#16, A1exsandro/portfolio3d#16, A1exsandro/cloud-native-lab-guide#20

---

## 6. References

- [ADR-0006 — OCI ARM A1.Flex instance](0006-compute-architecture.md)
- [ADR-0012 — AWS single-node K3s platform](0012-aws-single-node-k3s-platform.md)
- [OCI Always Free resources](https://docs.oracle.com/en-us/iaas/Content/FreeTier/freetier_topic-Always_Free_Resources.htm)
- [OCI public IP addresses](https://docs.oracle.com/iaas/Content/Network/Tasks/managingpublicIPs.htm)
