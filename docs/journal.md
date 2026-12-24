# Engineering Journal

This journal records the evolution of the Cloud Native Lab project.

Unlike the Git history, this document captures the reasoning, milestones and lessons learned throughout the project.

---

# 2026

## July

### Project Started

The Cloud Native Lab repository was created.

Objectives:

- Build a production-like Cloud Native Platform
- Use Oracle Cloud Always Free
- Apply Platform Engineering practices
- Document every architectural decision

---

### Repository Foundation

Completed:

- Initial repository structure
- Development workflow
- Documentation
- Roadmap
- Architecture
- Development conventions

---

### Architecture Defined

Major architectural decisions:

- Oracle Cloud Infrastructure
- Debian 13
- Terraform
- Ansible
- RKE2
- ArgoCD
- Longhorn
- Traefik
- Vault

---

# Lessons Learned

This section records important lessons discovered during implementation.

Examples:

- OCI networking considerations
- Terraform module organization
- Kubernetes operational improvements

---

# Future Notes

This journal is intentionally informal.

It serves as an engineering notebook documenting the evolution of the platform beyond commit messages and Architecture Decision Records.
---

### 2026-11-03 — OCI Compute Bootstrap

Completed:

- Installed and configured OCI CLI on the local Ubuntu workstation.
- Confirmed OCI authentication and São Paulo (`sa-saopaulo-1`) as the tenancy home region.
- Selected an Ubuntu 24.04 ARM64 image compatible with `VM.Standard.A1.Flex`.
- Implemented the reusable Terraform Compute module.
- Integrated the Compute module into the Always Free environment.
- Configured the instance for 2 OCPUs, 12 GB RAM and a 50 GB boot volume.
- Configured SSH public key injection.
- Restricted public SSH ingress to the administrator CIDR (`/32`).
- Successfully executed `terraform fmt` and `terraform validate`.

Terraform validation:

- Configuration is valid.
- Initial plan: 1 resource to add and 1 resource to change.
- SSH security rule update was successfully applied.
- Compute instance creation remains pending.

Blocker:

OCI returned `Out of host capacity` when attempting to provision the Ampere A1 instance in the São Paulo region.

This is an OCI infrastructure capacity limitation, not a Terraform configuration validation error.

Current state:

- Networking resources remain provisioned.
- SSH ingress is restricted to the configured administrator CIDR.
- No Compute instance was successfully created.
- The Compute module remains implemented and ready for another provisioning attempt when capacity becomes available.

Next steps:

- Retry Compute provisioning when regional capacity permits.
- Consider testing a smaller A1 configuration if necessary.
- Review the administrator public IP periodically and update `admin_cidr` if it changes.

---

## 2026-11-03 — AWS Network Foundation

### Summary

Successfully provisioned the initial AWS networking infrastructure
for the Cloud Native Lab using Terraform.

### AWS Account and Authentication

- AWS account configured.
- IAM Identity Center enabled in `sa-east-1`.
- Administrative identity: `cloud-native-admin`.
- Permission set: `AdministratorAccess`.
- AWS CLI profile: `cloud-native-lab`.
- Authentication validated through temporary SSO credentials.
- Monthly AWS budget configured: USD 10.

### Network Implementation

Created the initial AWS VPC architecture in São Paulo (`sa-east-1`).

| Component | Configuration |
|---|---|
| VPC | 10.20.0.0/16 |
| Public Subnet | 10.20.10.0/24 |
| Private Subnet | 10.20.20.0/24 |
| Availability Zone | sa-east-1a |
| Internet Gateway | Created |
| Public Route Table | Created |
| Private Route Table | Created |
| NAT Gateway | Not provisioned |

### Terraform Result

Deployment completed successfully:

- 9 resources added.
- 0 resources changed.
- 0 resources destroyed.

AWS account and region outputs were validated.

### Architectural Decisions

- AWS infrastructure uses an independent Terraform environment and state.
- Public and private network segmentation was adopted.
- NAT Gateway was excluded to avoid recurring costs.
- Initial deployment uses a single Availability Zone.
- Terraform is the infrastructure management tool.

### Next Steps

1. Review and commit AWS network architecture documentation.
2. Implement Security Groups.
3. Evaluate EC2 instance types and current pricing.
4. Provision an initial compute instance.
5. Prepare the foundation for future Kubernetes workloads.

### Related ADR

- ADR-0007: AWS Network Architecture.

---

## 2026-11-03 — Local Workstation Preparation and Storage Optimization

### Summary

Started preparing the local Ubuntu workstation to become the primary development and virtualization environment for the Cloud Native Lab.

The objective is to reduce infrastructure costs by prioritizing local resources before introducing additional remote infrastructure.

### Initial Environment Assessment

Workstation configuration:

- Operating System: Ubuntu 24.04
- CPU: AMD Ryzen 7 5800H
- CPU Resources: 8 cores / 16 threads
- Memory: Approximately 13.5 GiB
- Storage: NVMe SSD
- Virtualization: AMD-V / KVM support available
- Container Runtime: Docker Engine 29.3.0

### Storage Investigation

Initial disk assessment identified critical storage pressure:

- Root filesystem capacity: 247 GB.
- Initial disk usage: approximately 231 GB.
- Initial available space: approximately 4 GB.
- Initial utilization: approximately 99%.

The investigation identified significant storage consumption from:

- Docker build cache.
- Docker images and containers.
- Node.js and package manager caches.
- Android SDK and development tools.
- Gradle dependencies and build caches.
- Local development workspaces.

### Docker Storage Optimization

Docker storage usage was inspected using:

`docker system df -v`

The investigation identified approximately 36 GB of Docker build cache.

The build cache was removed using:

`docker builder prune -a`

This operation recovered approximately 34 GB of disk space.

Docker images, containers and persistent volumes were preserved.

### Development Cache Investigation

Additional cache directories were identified:

- Yarn cache.
- TypeScript cache.
- Python pip cache.
- Playwright browser cache.
- Gradle caches.

The npm cache cleanup was executed using:

`npm cache clean --force`

Other caches and development dependencies were inspected to identify further cleanup opportunities.

### Final Storage Assessment

After the cleanup activities:

| Metric | Initial | Current |
|---|---:|---:|
| Filesystem capacity | 247 GB | 247 GB |
| Used storage | 231 GB | 153 GB |
| Available storage | 4 GB | 83 GB |
| Utilization | 99% | 65% |

Approximately 78 GB of storage was recovered during the investigation and cleanup activities.

### Important Findings

- The workstation supports hardware virtualization through AMD-V.
- KVM kernel modules are available.
- Docker is already installed and operational.
- Ansible is not yet installed.
- `virsh` and `virt-manager` are not yet installed.
- Additional storage optimization opportunities remain in Android SDK and Gradle directories.

### Architectural Considerations

The local workstation will be prioritized as the initial development and virtualization environment.

This approach is aligned with ADR-0009 — Multi-Cloud Strategy and Infrastructure Evolution.

Local virtualization will be used to develop and validate infrastructure configurations before introducing additional remote resources.

### Next Steps

1. Review remaining storage optimization opportunities.
2. Install and configure KVM and Libvirt.
3. Install and configure Ansible.
4. Create the first Debian 13 virtual machine.
5. Establish a reproducible local infrastructure environment.
6. Document the virtualization architecture and automation procedures.

### Related ADRs

- ADR-0001 — Project Principles.
- ADR-0009 — Multi-Cloud Strategy and Infrastructure Evolution.

**## 2026-11-04 — Local Debian Virtualization and Ansible Bootstrap**

**### Summary**

Successfully established the first reproducible Debian 13 virtual machine in the local Cloud Native Lab environment.

The milestone covers local KVM/Libvirt virtualization, automated Debian installation, network configuration, SSH access, Ansible provisioning and Docker Engine installation.

**### Virtualization Environment**

Implemented the local virtualization environment using KVM and Libvirt.

Completed:

- Created the Debian 13 virtual machine `cnl-debian13-node01`.
- Configured 2 vCPUs and 3 GB RAM.
- Created a 30 GB QCOW2 virtual disk.
- Configured Libvirt NAT networking through `virbr0`.
- Configured DHCP reservation for the virtual machine.
- Automated Debian installation using Preseed.
- Configured the system timezone to `America/Cuiaba`.
- Enabled SSH and serial console access.

VM network configuration:

| Component | Configuration |
|---|---|
| VM | cnl-debian13-node01 |
| Operating System | Debian 13 |
| Kernel | 6.12.115 |
| vCPUs | 2 |
| Memory | 3 GB |
| Virtual Disk | 30 GB |
| Network | Libvirt default (NAT) |
| IP Address | 192.168.122.176 |
| Gateway | 192.168.122.1 |
| SSH | Port 22 |

A DHCP reservation was configured using the VM's MAC address to maintain a consistent IP address.

**### Network and Connectivity**

Completed:

- Configured Libvirt NAT networking.
- Enabled IP forwarding.
- Added the required UFW forwarding rule between `virbr0` and `wlo1`.
- Confirmed DHCP address assignment.
- Successfully established SSH connectivity from the Ubuntu host.

**### Ansible Bootstrap**

Implemented and executed the initial Ansible provisioning workflow.

The bootstrap playbook includes:

- Common system configuration.
- Hostname and timezone configuration.
- APT package updates and upgrades.
- Essential infrastructure packages.
- QEMU Guest Agent.
- OpenSSH server configuration.
- SSH public key deployment.
- Additional infrastructure tools.

The first execution completed successfully.

Ansible execution result:

| Metric | Result |
|---|---:|
| Successful tasks | 14 |
| Changed tasks | 4 |
| Failed tasks | 0 |
| Unreachable hosts | 0 |

**### Idempotency Validation**

Executed the bootstrap playbook a second time to validate idempotency.

Result:

- 13 tasks completed successfully.
- 0 changes.
- 0 failures.
- 0 unreachable hosts.

This confirms that the bootstrap playbook maintains the desired system state without unnecessary modifications on subsequent executions.

**### Docker Engine Installation**

Implemented and executed the independent Docker Ansible role.

Installed components:

- Docker Engine Community.
- Docker CLI.
- Containerd.
- Docker Buildx.
- Docker Compose Plugin.

The Docker service was successfully installed and enabled.

The administrative user `cnladmin` was configured as a member of the `docker` group.

Initial validation confirmed Docker Engine and Docker Compose client availability.

A permission error occurred when attempting to access `/var/run/docker.sock` immediately after installation. This is expected when the current login session has not yet refreshed its group membership.

Docker container execution remains pending validation after reconnecting the SSH session.

**### Engineering Decisions**

- Kept Docker installation separate from the general Debian bootstrap.
- Maintained independent Ansible roles for system preparation and container runtime installation.
- Used the official Docker APT repository.
- Adopted DHCP reservation for predictable local VM addressing.
- Retained SSH key-based administration.
- Used local virtualization as the initial infrastructure validation environment.

**### Lessons Learned**

- Libvirt NAT forwarding must be compatible with the host firewall configuration.
- Debian installation and post-installation serial console configuration require separate consideration.
- Ansible privilege escalation requires an explicit become password when credentials are not stored.
- Linux group membership changes require a new login session to take effect.
- Idempotency validation is essential before expanding infrastructure automation.

**### Current State**

- Local KVM/Libvirt environment operational.
- Debian 13 virtual machine provisioned.
- SSH connectivity validated.
- DHCP reservation configured.
- Ansible bootstrap completed.
- Bootstrap idempotency confirmed.
- Docker Engine and Compose Plugin installed.
- Docker socket permissions awaiting final validation.

**### Next Steps**

1. Validate Docker access after reconnecting the SSH session.
2. Execute the `hello-world` container.
3. Validate Docker role idempotency.
4. Review and commit the Docker provisioning implementation.
5. Expand the local infrastructure automation.
6. Prepare the environment for future RKE2 cluster deployment.

---

# 2026-11-04 — Local Infrastructure, Ansible Automation and K3s Deployment

### Summary

Successfully established the first reproducible Kubernetes environment in the local Cloud Native Lab infrastructure.

The milestone covers local KVM/Libvirt virtualization, automated Debian 13 installation, network configuration, Ansible provisioning, Docker Engine installation, K3s deployment, administrative access configuration and Kubernetes cluster validation.

The first single-node Kubernetes cluster is now operational and managed through Ansible.

### Virtualization Environment

Implemented the local virtualization environment using KVM and Libvirt.

Completed:

- Created the Debian 13 virtual machine `cnl-debian13-node01`.
- Configured 2 vCPUs and 3 GB RAM.
- Created a 30 GB QCOW2 virtual disk.
- Configured Libvirt NAT networking through `virbr0`.
- Configured DHCP reservation for the virtual machine.
- Automated Debian installation using Preseed.
- Configured the system timezone to `America/Cuiaba`.
- Enabled SSH and serial console access.
- Established stable network addressing through DHCP reservation.

VM network configuration:

| Component | Configuration |
|---|---|
| VM | cnl-debian13-node01 |
| Operating System | Debian 13 |
| Kernel | 6.12.115 |
| vCPUs | 2 |
| Memory | 3 GB |
| Virtual Disk | 30 GB |
| Network | Libvirt default (NAT) |
| IP Address | 192.168.122.176 |
| Gateway | 192.168.122.1 |
| SSH | Port 22 |

A DHCP reservation was configured using the VM MAC address `52:54:00:5a:c4:82` to maintain a consistent IP address.

### Network and Connectivity

Completed:

- Configured Libvirt NAT networking.
- Enabled IP forwarding.
- Added the required UFW forwarding rule between `virbr0` and `wlo1`.
- Confirmed DHCP address assignment.
- Successfully established SSH connectivity from the Ubuntu host.
- Corrected the DHCP reservation after identifying a MAC address mismatch.

The VM is accessible through SSH using its reserved address.

### Ansible Bootstrap

Implemented and executed the initial Ansible provisioning workflow.

The bootstrap playbook includes:

- Common system configuration.
- Hostname and timezone configuration.
- APT package updates and upgrades.
- Essential infrastructure packages.
- QEMU Guest Agent.
- OpenSSH server configuration.
- SSH public key deployment.
- Additional infrastructure tools.

The first execution completed successfully.

Ansible execution result:

| Metric | Result |
|---|---:|
| Successful tasks | 14 |
| Changed tasks | 4 |
| Failed tasks | 0 |
| Unreachable hosts | 0 |

### Idempotency Validation

Executed the bootstrap playbook a second time to validate idempotency.

Result:

- 13 tasks completed successfully.
- 0 changes.
- 0 failures.
- 0 unreachable hosts.

This confirms that the bootstrap playbook maintains the desired system state without unnecessary modifications on subsequent executions.

### Docker Engine Installation

Implemented and executed the independent Docker Ansible role.

Installed components:

- Docker Engine Community.
- Docker CLI.
- Containerd.
- Docker Buildx.
- Docker Compose Plugin.

The Docker service was successfully installed and enabled.

The administrative user `cnladmin` was configured as a member of the `docker` group.

Validation completed successfully:

- Docker Engine version verified.
- Docker Compose version verified.
- Docker socket access validated after reconnecting the SSH session.
- Docker container execution validated using the official `hello-world` image.

Docker installation and container execution were successfully validated.

Docker remains independent from the Kubernetes installation because K3s provides its own containerd runtime.

### Current State

- Docker Engine installed and operational.
- Docker Compose Plugin installed and operational.
- Docker socket permissions validated.
- Docker container execution confirmed.
- Docker provisioning role implemented.

Docker validation is complete.

### Kubernetes Distribution Strategy

Created and accepted ADR-0011 — Kubernetes Distribution Strategy.

The decision establishes K3s as the primary Kubernetes distribution for the initial Cloud Native Lab implementation.

The strategy considers:

- K3s as the primary lightweight distribution.
- kubeadm as a future upstream Kubernetes implementation.
- RKE2 as an enterprise-oriented alternative.
- Talos Linux as an optional future experiment.

The architecture prioritizes reproducible deployments across local virtualization and cloud providers.

### K3s Ansible Implementation

Implemented a dedicated Ansible role for K3s installation.

Created:

- `roles/k3s/defaults/main.yml`
- `roles/k3s/tasks/main.yml`
- `roles/k3s/handlers/main.yml`
- `roles/k3s/templates/config.yaml.j2`
- `playbooks/kubernetes.yml`

The Kubernetes installation is independent from the general Debian bootstrap and Docker provisioning workflows.

K3s configuration:

| Component | Configuration |
|---|---|
| Distribution | K3s |
| Version | v1.36.5+k3s1 |
| Operating System | Debian 13 |
| Runtime | containerd |
| Topology | Single-node |
| Datastore | SQLite |
| CNI | Flannel |
| Ingress Controller | Traefik |
| Storage Provisioner | Local Path Provisioner |
| Installation | Ansible |

The K3s installation uses the official installer with a version explicitly pinned through Ansible variables.

### Kubernetes Cluster Deployment

Successfully installed K3s on `cnl-debian13-node01` using the dedicated Ansible playbook.

The installation completed without failures.

Initial execution result:

| Metric | Result |
|---|---:|
| Successful tasks | 8 |
| Changed tasks | 5 |
| Failed tasks | 0 |
| Unreachable hosts | 0 |

The K3s systemd service was successfully enabled and started.

Cluster validation confirmed:

| Component | Status |
|---|---|
| K3s Service | Active |
| Control Plane | Ready |
| CoreDNS | Running |
| Traefik | Running |
| Metrics Server | Running |
| Local Path Provisioner | Running |
| Service LoadBalancer | Running |

Node configuration:

| Component | Value |
|---|---|
| Node | cnl-debian13-node01 |
| Internal IP | 192.168.122.176 |
| Kubernetes Version | v1.36.5+k3s1 |
| Container Runtime | containerd://2.3.4-k3s1.36 |
| Node Status | Ready |

### Kubernetes Administrative Access

Configured administrative kubeconfig access through Ansible.

The implementation provides two administration paths:

**Local workstation:**

- Kubeconfig: `~/.kube/cloud-native-lab.yaml`
- API Server: `https://192.168.122.176:6443`
- File permissions: `0600`

**Debian virtual machine:**

- Kubeconfig: `/home/cnladmin/.kube/config`
- File permissions: `0600`
- Environment variable: `KUBECONFIG`
- K3s client configuration override: `K3S_CONFIG_FILE=/dev/null`

The environment configuration avoids permission warnings caused by the K3s client attempting to read root-protected configuration files.

Administrative access was successfully validated from both the Ubuntu workstation and the Debian VM.

Validated commands:

- `kubectl get nodes`
- `kubectl get pods -A`

Both access paths successfully communicate with the same Kubernetes cluster without requiring sudo.

Kubeconfig files contain administrative credentials and must remain outside the Git repository.

### Ansible Quality and Validation

Validated the Kubernetes playbook using Ansible syntax checking and Ansible Lint.

Results:

- Syntax validation passed.
- Ansible Lint passed.
- Production profile requirements satisfied.
- No lint failures.
- No lint warnings.

The K3s playbook was executed again to validate idempotency.

The second execution completed successfully without failures.

### Engineering Decisions

- Kept Docker installation separate from the general Debian bootstrap.
- Kept K3s installation independent from Docker provisioning.
- Selected K3s as the initial Kubernetes distribution.
- Pinned the Kubernetes distribution version through Ansible variables.
- Used containerd as the Kubernetes container runtime.
- Retained Flannel as the initial CNI.
- Retained Traefik as the initial ingress controller.
- Used SQLite as the initial K3s datastore.
- Preserved administrative kubeconfig permissions.
- Configured administrative access from both the workstation and the VM.
- Kept Kubernetes installation and configuration reproducible through Ansible.
- Maintained local virtualization as the initial infrastructure validation environment.

### Lessons Learned

- DHCP reservations must match the actual VM MAC address.
- Libvirt NAT forwarding must be compatible with the host firewall configuration.
- Ansible privilege escalation requires an explicit become password when credentials are not stored.
- SSH authentication and Ansible privilege escalation are separate concerns.
- K3s provides its own containerd runtime and does not require Docker Engine.
- K3s administrative kubeconfig permissions must be handled carefully.
- K3s client configuration can produce permission warnings when a non-root user accesses root-protected configuration files.
- Kubernetes administration can be performed remotely through a protected kubeconfig.
- Ansible syntax validation and linting should be performed before provisioning.
- Idempotency validation is essential before expanding infrastructure automation.
- A single-node Kubernetes cluster is suitable for initial development but does not provide high availability.
- The initial VM memory allocation will need to be reviewed before deploying multiple infrastructure services.

### Current State

- Local KVM/Libvirt environment operational.
- Debian 13 virtual machine provisioned.
- Stable DHCP reservation configured.
- SSH connectivity validated.
- Ansible bootstrap completed.
- Bootstrap idempotency confirmed.
- Docker Engine and Compose Plugin installed.
- K3s installed through Ansible.
- Kubernetes control plane operational.
- Node status Ready.
- CoreDNS operational.
- Traefik operational.
- Metrics Server operational.
- Local Path Provisioner operational.
- Administrative kubeconfig configured on the workstation.
- Administrative kubeconfig configured inside the VM.
- Kubernetes playbook syntax validation passed.
- Ansible Lint production profile passed.
- K3s idempotency validation completed successfully.

### Next Steps

1. Review and commit the K3s Ansible implementation.
2. Update and consolidate the project documentation.
3. Validate Docker container execution and Docker role idempotency.
4. Review the local Kubernetes networking architecture.
5. Evaluate persistent storage requirements and limitations of the single-node environment.
6. Define the initial Kubernetes namespace and application deployment structure.
7. Prepare PostgreSQL, Keycloak and MinIO deployment configurations.
8. Deploy the Vocabulary API and web frontend.
9. Evaluate resource allocation before deploying the complete application stack.
10. Prepare the automation architecture for future Contabo, OCI and AWS implementations.

---

## 2026-11-04 — Local PostgreSQL Deployment on K3s

### Objective

Deploy the first database service in the local Cloud Native Lab Kubernetes environment.

The goal was to establish a reusable PostgreSQL foundation for future platform applications, starting with Keycloak and Vocabulary.

### Environment

- Operating System: Debian 13
- Kubernetes Distribution: K3s
- Kubernetes Version: v1.36.5+k3s1
- Node: `cnl-debian13-node01`
- Namespace: `database`
- PostgreSQL Image: `postgres:18.6-bookworm`

### Implementation

The PostgreSQL deployment was organized using Kustomize, separating reusable base manifests from environment-specific configuration.

The resulting structure:

```text
platform/kubernetes/
├── base/
│   └── postgresql/
│       ├── kustomization.yaml
│       ├── namespace.yaml
│       ├── pvc.yaml
│       ├── service.yaml
│       └── statefulset.yaml
├── overlays/
│   └── local/
│       └── postgresql/
│           ├── kustomization.yaml
│           └── secrets/
│               └── postgres-password
└── secrets/
    └── local/
```

The deployment includes:

- PostgreSQL StatefulSet with one replica.
- PersistentVolumeClaim requesting 10 GiB.
- `local-path` StorageClass.
- Headless Kubernetes Service on port 5432.
- Dedicated `database` namespace.
- Kubernetes Secret generated through Kustomize `secretGenerator`.

### Secret Management

A local password file was generated and stored outside Git tracking.

The `.gitignore` configuration was updated to prevent local credentials from being committed.

Kustomize initially rejected references to files outside the overlay directory due to its security restrictions.

The configuration was reorganized so that the password file resides inside the local overlay directory. This allowed Kustomize to generate the Secret without disabling its security protections.

### Deployment and Validation

The following resources were successfully created:

- Namespace: `database`
- Secret: `postgresql-credentials`
- Service: `postgresql`
- PersistentVolumeClaim: `postgresql-data`
- StatefulSet: `postgresql`

Validation results:

| Component | Result |
|---|---|
| PostgreSQL Pod | Running |
| StatefulSet | 1/1 Ready |
| PersistentVolumeClaim | Bound |
| Persistent Storage | 10 GiB |
| StorageClass | local-path |
| Service | Headless, port 5432 |
| Container Restarts | 0 |

PostgreSQL initialization completed successfully.

The database logs confirmed that PostgreSQL 18.6 was ready to accept connections.

A connection test was also performed inside the container:

```sql
SELECT version(), current_user, current_database();
```

The test successfully returned:

- PostgreSQL version: 18.6
- Current user: `postgres_admin`
- Current database: `postgres_admin`

This validated local database access. Password authentication over the Kubernetes network remains a separate validation task.

### Lessons Learned

- Kustomize restricts references to files outside the current build directory.
- `secretGenerator` provides a convenient way to generate Kubernetes Secrets from local files.
- Sensitive credentials must remain outside Git tracking.
- StatefulSets and persistent volumes provide a suitable foundation for stateful workloads.
- A successful Kubernetes deployment must be followed by application-level connectivity tests.

### Future Notes

The following tasks remain planned:

1. Configure and verify password authentication for network connections.
2. Review PostgreSQL authentication settings, including the local `trust` authentication warning observed during initialization.
3. Create dedicated databases and users for Keycloak and Vocabulary.
4. Implement a PostgreSQL backup strategy.
5. Monitor memory consumption as additional platform services are deployed.

### Milestone

The first stateful database service was successfully deployed in the local Cloud Native Lab Kubernetes environment.

This establishes the database foundation for the next platform components.

## 2026-11-05 — AWS Ohio PostgreSQL, Keycloak and HTTPS Deployment

### Objective

Deploy the core identity and database services in the Cloud Native Lab AWS environment.

The goal was to establish a production-oriented foundation for future applications, including Vocabulary, using K3s, PostgreSQL, Keycloak, Traefik, and cert-manager.

### Environment

- Cloud Provider: AWS
- Region: `us-east-2` (Ohio)
- Operating System: Debian 13
- Instance Type: `m7i-flex.large`
- Instance Resources: 2 vCPU, 8 GiB RAM
- Root Volume: 40 GiB gp3
- Kubernetes Distribution: K3s
- Kubernetes Version: v1.36.5+k3s1
- Container Runtime: containerd 2.3.4-k3s1
- Node: `cnl-aws-ohio-node01`
- Node Private IP: `10.20.10.125`
- PostgreSQL Image: `postgres:18.6-bookworm`
- Keycloak Image: `quay.io/keycloak/keycloak:26.8.1`

### Infrastructure and Access

The AWS environment was provisioned using Terraform.

The infrastructure includes:

- VPC with CIDR `10.20.0.0/16`.
- Public subnet for the K3s node.
- Internet Gateway and public routing.
- EC2 Security Group with restricted SSH and Kubernetes API access.
- Public HTTP and HTTPS access for application traffic.
- K3s configured as a single-node cluster.

A dedicated kubeconfig was configured on the workstation, using the `kubectl-aws` alias to avoid accidentally targeting the work production cluster.

### PostgreSQL Deployment

PostgreSQL was deployed in the `database` namespace using Kustomize.

The AWS overlay reuses the PostgreSQL base manifests and provides environment-specific credentials.

The deployment includes:

- StatefulSet with one replica.
- PersistentVolumeClaim requesting 10 GiB.
- `local-path` StorageClass.
- Headless Service on port 5432.
- Kubernetes Secret generated through Kustomize.
- Initialization script mounted through a ConfigMap.

A database and dedicated user for Keycloak were created during PostgreSQL initialization:

- Database: `keycloak`
- User: `keycloak_user`
- Administrative database user: `postgres_admin`

Validation confirmed that the database and role were created successfully and that `keycloak_user` could connect to the `keycloak` database.

The PostgreSQL pod reached `1/1 Ready`, and the PVC reached `Bound`.

### Secret Management

Environment-specific credentials are stored in local files under the AWS overlays and excluded from Git tracking.

Kustomize `secretGenerator` is used to create Kubernetes Secrets.

During deployment, a password authentication mismatch was identified between PostgreSQL and Keycloak.

The investigation revealed that password files generated with `openssl rand -hex 32` contained an additional newline character.

The administrative password file was regenerated using:

```bash
openssl rand -hex 32 | tr -d '\n' > keycloak-admin-password
```

The resulting password contains exactly 64 bytes.

The Keycloak administrative password was reset using the official `kcadm.sh` administration utility.

No PostgreSQL PVC or Keycloak database data was deleted during recovery.

### Keycloak Deployment

Keycloak 26.8.1 was deployed in the `identity` namespace.

The deployment uses PostgreSQL through the internal Kubernetes Service:

```text
postgresql.database.svc.cluster.local:5432
```

The initial startup failed because PostgreSQL rejected the password supplied by Keycloak.

After correcting the database password, Keycloak successfully connected to PostgreSQL, initialized its database schema, and completed the master realm bootstrap.

Validation confirmed:

- Keycloak Pod: `1/1 Running`
- Deployment: `1/1 Available`
- Internal Service: `ClusterIP`, port 8080
- PostgreSQL connectivity: successful
- Master realm initialization: successful

### DNS and Public Access

The following DNS records were configured to point to the AWS EC2 public IP:

- `keycloak.nst.art.br`
- `api.vocabulary.nst.art.br`
- `vocabulary.nst.art.br`

DNS resolution was verified using `dig`.

The public DNS records resolved to the AWS instance.

### cert-manager and Let's Encrypt

cert-manager version `v1.21.3` was installed using the official release manifest.

The installation created the required CRDs and the following components:

- cert-manager
- cert-manager-cainjector
- cert-manager-webhook

All three Deployments successfully reached their ready state.

A production ACME ClusterIssuer was configured:

- Name: `letsencrypt-prod`
- Certificate Authority: Let's Encrypt Production
- Challenge: HTTP-01
- Ingress Controller: Traefik

The ACME account was successfully registered.

### Keycloak HTTPS Ingress

A Kubernetes Ingress was created for:

```text
keycloak.nst.art.br
```

The Ingress uses Traefik and cert-manager annotations.

The certificate was successfully issued and stored in the Kubernetes Secret:

```text
identity/keycloak-tls
```

Certificate validation confirmed:

- Certificate: `keycloak-tls`
- Status: `Ready=True`
- Not Before: 2026-11-05
- Expiration: 2027-02-03
- Scheduled Renewal: 2027-01-04

The Keycloak deployment was configured with:

- HTTP enabled internally.
- Public HTTPS hostname.
- Forwarded proxy headers using `xforwarded`.

Public HTTPS validation returned:

```text
HTTP/2 302
location: https://keycloak.nst.art.br/admin/
```

The OpenID Connect discovery endpoint also returned the expected metadata, including the public HTTPS issuer:

```text
https://keycloak.nst.art.br/realms/master
```

This confirmed successful external access and correct issuer configuration.

### Administrative Account Recovery

The initial bootstrap administrator password contained a trailing newline, causing login failures.

The administrative session was recovered using the password stored in the running Keycloak container and the `kcadm.sh` utility.

A permanent administrative user named `cnl-admin` was created and enabled.

The administrative role configuration is still under investigation. The temporary bootstrap administrator must remain available until the permanent account has been fully validated.

The temporary account has not yet been removed.

### Lessons Learned

- Dedicated kubeconfig aliases help prevent accidental operations against unrelated Kubernetes clusters.
- Kustomize overlays provide a reusable way to separate local and AWS configurations.
- Password files generated by OpenSSL must be handled carefully because the default output includes a trailing newline.
- PostgreSQL initialization scripts execute only during initial database initialization.
- Keycloak bootstrap environment variables do not automatically reset credentials on subsequent restarts.
- `kcadm.sh` is useful for recovering and managing Keycloak administrative accounts.
- cert-manager can automate Let's Encrypt certificate issuance and renewal through HTTP-01 challenges.
- Traefik can terminate public HTTPS while Keycloak continues using HTTP internally.
- The public OpenID Connect issuer must match the externally accessible HTTPS hostname.

### Future Notes

The following tasks remain planned:

1. Complete permanent Keycloak administrator role assignment and remove the temporary bootstrap account after validation.
2. Review and harden public access to the Keycloak administration console.
3. Deploy the Vocabulary FastAPI backend.
4. Configure JWT validation between Vocabulary API and Keycloak.
5. Deploy the React frontend.
6. Configure public Ingress resources for the API and frontend.
7. Implement PostgreSQL backup and recovery procedures.
8. Review persistent storage and disk capacity on the EC2 instance.
9. Introduce GitOps reconciliation with ArgoCD after the application deployment structure is stable.

### Milestone

The Cloud Native Lab AWS Ohio environment successfully reached its first externally accessible identity service.

PostgreSQL is operational, Keycloak is connected to the database, and public HTTPS is working with an automatically managed Let's Encrypt certificate.

This establishes the identity and database foundation for the Vocabulary application deployment.

## 2026-11-05 — Private Container Registry and MinIO Community Deployment

### Objective

Establish a private container image registry and an S3-compatible object storage service inside the Cloud Native Lab AWS Ohio Kubernetes cluster.

The objective was to provide reusable infrastructure for application image distribution and object storage, preparing the environment for the deployment of the Vocabulary API and frontend.

### Environment

- Cloud provider: AWS
- Region: us-east-2 (Ohio)
- Kubernetes distribution: K3s
- Kubernetes version: v1.36.5+k3s1
- Node: cnl-aws-ohio-node01
- Operating system: Debian GNU/Linux 13 (Trixie)
- Container runtime: containerd
- Ingress controller: Traefik
- Certificate management: cert-manager
- Certificate issuer: Let's Encrypt production
- DNS domain: nst.art.br

### Private Container Registry

Deployed CNCF Distribution Registry 3 as the private container image registry for Cloud Native Lab.

Configuration:

- Namespace: registry
- Image: registry:3.1.2
- Replicas: 1
- Service type: ClusterIP
- Internal port: 5000
- Persistent storage: 5 GiB
- StorageClass: local-path
- Storage backend: filesystem
- Authentication: HTTP Basic Authentication using bcrypt
- External endpoint: https://registry.nst.art.br
- TLS: cert-manager with Let's Encrypt
- Ingress controller: Traefik

The registry uses a persistent volume claim named registry-data and stores image layers in the filesystem.

Authentication is configured through a Kubernetes Secret generated from a local htpasswd file. The internal registry HTTP secret is also stored in a Kubernetes Secret.

Both credential files are excluded from Git through .gitignore.

The registry is independent of MinIO, avoiding a circular dependency between image distribution and object storage.

### Registry Validation

The deployment was validated successfully:

- Registry Pod reached Running state.
- Persistent volume claim reached Bound state.
- Internal ClusterIP Service was created.
- Ingress was configured for registry.nst.art.br.
- HTTPS access was successfully established.
- Unauthenticated API requests returned HTTP 401.
- Authenticated requests using registry-admin returned HTTP 200.
- Docker authentication and subsequent image push/pull testing were prepared as the registry usage workflow.

The registry endpoint is:

https://registry.nst.art.br

Image naming convention:

registry.nst.art.br/<application>:<version>

Examples:

- registry.nst.art.br/vocabulary-api:<version>
- registry.nst.art.br/vocabulary-front:<version>
- registry.nst.art.br/minio-community:<version>

### MinIO Community Image

Created a dedicated Dockerfile to build MinIO Community from its official source repository.

The build process uses a multi-stage Docker image:

- Build environment: Go 1.24.8
- Runtime environment: Debian 13 slim
- Source repository: github.com/minio/minio
- Source revision: 7aac2a2c5b7c882e68c1ce017d8256be2feea27f

The resulting image was published to the private registry using the tag:

registry.nst.art.br/minio-community:7aac2a2

The image reported the following application version during validation:

DEVELOPMENT.2026-02-12T20-18-48Z

This build is based on the MinIO Community source code. The upstream repository was archived in April 2026, so this deployment requires maintaining the build process and evaluating future security and compatibility risks.

### MinIO Kubernetes Deployment

Deployed MinIO Community as a single-replica StatefulSet.

Configuration:

- Namespace: storage
- Workload: StatefulSet
- Replicas: 1
- S3 API port: 9000
- Console port: 9001
- Service type: ClusterIP
- Persistent storage: 10 GiB
- StorageClass: local-path
- Storage backend: filesystem
- Image registry: registry.nst.art.br

The deployment uses a dedicated Kubernetes Secret for MinIO root credentials.

A separate imagePullSecret provides Kubernetes access to the private container registry.

Two Services were configured:

- minio: S3 API and administrative console.
- minio-headless: StatefulSet network identity.

The S3 API is internally accessible through:

http://minio.storage.svc.cluster.local:9000

The administrative console is available through port-forwarding:

kubectl-aws port-forward -n storage svc/minio 9001:9001

No public Ingress was created for MinIO. Both interfaces remain internal to the cluster, reducing unnecessary external exposure.

### MinIO Validation

The deployment was validated successfully:

- MinIO StatefulSet reached Running state.
- MinIO Pod reached 1/1 Ready.
- Persistent volume claim was provisioned and Bound.
- MinIO logs confirmed successful initialization.
- S3 API started on port 9000.
- Web console started on port 9001.
- Administrative console access was confirmed using the locally stored root credentials.

### Secret Management

Sensitive values are stored locally and generated as Kubernetes Secrets.

Registry credentials:

- registry-auth
- registry-runtime

MinIO credentials:

- minio-credentials

Image pull credentials:

- registry-pull-credentials

Secret source files are stored under the respective AWS overlay secrets directories.

The .gitignore configuration excludes these files from version control while preserving .gitkeep placeholders.

No passwords or authentication tokens are committed to the repository.

### Storage and Availability Considerations

Both services use the K3s local-path StorageClass.

Registry storage allocation: 5 GiB.

MinIO storage allocation: 10 GiB.

The current AWS EC2 instance has a 40 GiB EBS volume.

The local-path provisioner does not support dynamic PVC expansion through Kubernetes in the current configuration. Storage capacity must therefore be monitored at the node filesystem level.

Both services run as single replicas on a single K3s node. They do not provide high availability or node-level storage redundancy.

Future storage improvements may include Longhorn or another storage backend with volume expansion and replication capabilities.

### Git and Version Control

The implementation was consolidated in the feature branch:

feature/private-registry-minio

Implementation commits:

- dab5f7e — feat(kubernetes): deploy private container registry
- 544d4ee — feat(kubernetes): deploy private registry and MinIO

The implementation was integrated into develop and subsequently promoted to main.

Release merge commit:

- 7580dcf — release: deploy private registry and MinIO

### Lessons Learned

- A private registry provides a central image distribution point for all application repositories.
- Keeping the registry independent of MinIO avoids circular service dependencies.
- Image pull credentials must be configured separately inside Kubernetes.
- Registry authentication must be protected by HTTPS.
- Locally generated secrets must remain outside Git.
- Persistent volumes are essential for registry layers and object storage.
- Single-node local-path storage is suitable for the initial environment but does not provide high availability.
- Building MinIO from source requires pinning the source revision and maintaining a reproducible build process.

### Future Notes

- Configure automated image builds and publishing through GitHub Actions.
- Establish image versioning conventions for application repositories.
- Create dedicated MinIO application credentials with restricted permissions.
- Create the vocabulary bucket.
- Validate S3 operations, including bucket creation, upload, download and persistence.
- Integrate MinIO with vocabulary-api.
- Deploy the Vocabulary API using the private registry.
- Deploy the Vocabulary frontend using the private registry.
- Evaluate storage expansion and backup strategies.

### Milestone

Private container image distribution and S3-compatible object storage are now available in the Cloud Native Lab AWS Ohio cluster.

The infrastructure is prepared for the next milestone: deploying the Vocabulary API with PostgreSQL, MinIO and Keycloak integration.

## 2026-11-06 — Vocabulary Authentication, AI Generation and Media Fixes

### Objective

Resolve the HTTP 401 errors between the Vocabulary frontend and API, then restore the features that the 401 had hidden: category and text generation, and word images and audio.

### Root Causes

| Symptom | Cause | Evidence |
|---|---|---|
| 401 with "bearer token is required" | The running frontend image had no Axios interceptor | No `Bearer` in the served bundle; no introspection event in Keycloak |
| 401 with "token invalid or expired" | `vocabulary-api-admin` was not in the token audience | Keycloak `INTROSPECT_TOKEN_ERROR`: "Client 'vocabulary-api-admin' is not in the token audience" |
| 500 on category and text generation | The hard-coded OpenRouter model was retired | `KeyError: 'choices'`; OpenRouter returned HTTP 404 for the model |
| Word and text media did not load | Presigned URLs used the internal cluster endpoint | Generated URLs pointed to `minio.storage.svc.cluster.local` |

Frontend image `0.0.1` also crashed as non-root because it lacked the `/tmp` nginx configuration. While the rollout was stuck, the previous `0.0.4` pod kept serving traffic.

### Keycloak Configuration

This configuration exists only in Keycloak and must be recreated if the realm is rebuilt.

- Realm: `Vocabulary`
- Location: Clients → `vocabulary-app` → Client scopes → `vocabulary-app-dedicated` → Mappers
- Mapper type: Audience
- Name: `aud-vocabulary-api-admin`
- Included Client Audience: `vocabulary-api-admin`
- Included Custom Audience: empty
- Add to access token: ON

Issued access tokens must contain exactly `vocabulary-api-admin` in `aud`. A trailing space in the value was found during this work, so check the value in Client scopes → Evaluate.

### Deployed Versions

| Component | Version | Digest prefix |
|---|---|---|
| vocabulary-app | 0.0.5 | `33cf06ce755a` |
| vocabulary-api | 0.0.3 | `69fd0291994c` |

The API ConfigMap now sets `OPENROUTER_MODEL` to `nvidia/nemotron-3.5-lightning:free`.

### Validation

- Frontend requests returned HTTP 200 and Keycloak logged no introspection errors.
- Categories, words and texts were created through the application.
- Word images and audio were confirmed working in the browser by the user.

### Git and Version Control

- my-vocabulary: 6fa7da3 — chore: new deploy
- vocabulary-api: 9246a78 — fix(openrouter): replace retired model and surface HTTP errors
- vocabulary-api: fa58b01 — fix(media): presign browser URLs with the public S3 endpoint
- cloud-native-lab: f151062 — fix(kubernetes): deploy vocabulary authentication and media fixes

Images `vocabulary-api:0.0.2` and `0.0.3` were built from the uncommitted working tree before these commits, so their revision label ends in `-dirty`.

### Lessons Learned

- Compare the served bundle with the source; the Git history alone did not show what was running.
- Keycloak events give the exact introspection failure, while API logs only show the 401.
- A client that reads a response without checking its status hides the real upstream error.
- Free AI models can be retired or rate limited without notice, so the model should remain configurable.
- Presigned URLs must be signed for the host the browser will use.

### Future Notes

- Evaluate a dedicated introspection client instead of `vocabulary-api-admin` in the token audience.
- Rebuild the API image from a committed revision at the next release.
- Disable SQLAlchemy statement logging, which writes user identifiers to the API logs.
- Resolve the circular import between `get_words_by_user` and `app.modules`.
- Review Registry tags against the images in use before any further cleanup.

### End-of-Day Status

The application is working in production, but the source of its running versions has not been published yet.

| Repository | Branch | Local | Remote branch | Status |
|---|---|---|---|---|
| my-vocabulary | main | 6fa7da3 | 6fa7da3 | Published; no `develop` branch on the remote |
| vocabulary-api | feature/vocabulary-api-container | fa58b01 | 722568b | Two commits not pushed; `main` is at 3f5c874 and there is no remote `develop` |
| cloud-native-lab | feature/vocabulary-auth-media-fixes | this branch | Not created | Not pushed; `main` is at 09dc293 and `develop` at f4d8c27 |

Registry tags found by direct lookup:

| Image | Tags present | In use |
|---|---|---|
| vocabulary-app | 0.0.1, 0.0.2, 0.0.3, 0.0.4, 0.0.5 | 0.0.5 |
| vocabulary-api | 0.0.1, 0.0.2, 0.0.3 | 0.0.3 |
| minio-community | 7aac2a2 | Not checked in this work |

The earlier cleanup of `vocabulary-app` tags `0.0.2` to `0.0.4` is not reflected in the Registry. Tag `0.0.1` cannot run under the current non-root Deployment.

Do not run `kubectl-aws apply -k` from `main` until this branch is merged, because `main` still has `vocabulary-app:0.0.4` and `vocabulary-api:0.0.1`.

### Next Steps

1. Push the `vocabulary-api` and `cloud-native-lab` branches.
2. Merge the `cloud-native-lab` branch into `develop`, then promote it to `main`.
3. Confirm that `kubectl-aws diff -k` from `main` reports no changes.
4. Define how `vocabulary-api` reaches `main`, since its deployed code is only on a feature branch.
5. Decide which Registry tags to keep, then clean up without removing images in use or rollback targets.
6. Build the next API image from a committed revision and turn off SQLAlchemy statement logging.

### Publication Update — 2026-11-07

- vocabulary-api: `feature/vocabulary-api-container` was merged into `main` with a merge commit. The remote has no `develop` branch, and the GitHub CLI was not available for a pull request.
- cloud-native-lab: this branch was merged into `develop` and promoted to `main`.
- Before the merge, `kubectl-aws diff -k` against these manifests reported no changes, so applying from `main` now matches production.
- my-vocabulary already had the frontend change on `main`.

Still pending: Registry cleanup, and the next API image built from a committed revision with SQLAlchemy statement logging disabled.

### Registry Cleanup — 2026-11-07

Unused Vocabulary tags were deleted with user approval. Before deletion, each tag was confirmed unused by every pod in the cluster and its digest was compared with the kept tags.

| Image | Deleted | Kept |
|---|---|---|
| vocabulary-app | 0.0.1, 0.0.2, 0.0.3 | 0.0.4 (rollback), 0.0.5 (in use) |
| vocabulary-api | 0.0.1 | 0.0.2 (rollback), 0.0.3 (in use) |
| minio-community | — | 7aac2a2 |

- Tags were deleted by digest through the Registry API, and each request returned HTTP 202.
- Deletion is enabled by `storage.delete.enabled: true` in the image's default `/etc/distribution/config.yml`, so no Registry configuration change was needed.
- Garbage collection has not run, so the deleted layers still use disk space (174.6 MiB in total after deletion, against a 5 GiB volume). It requires putting the Registry in read-only mode and restarting it.

## 2026-11-12 — Vocabulary API 0.0.4 and Registry Garbage Collection Assessment

### Objective

Close the two items left open on 2026-11-07: build the next API image from a committed revision with SQLAlchemy statement logging disabled, and assess Registry garbage collection.

### Cluster Access

At first, `kubectl-aws` timed out when connecting to the Kubernetes API on port 6443, although the public HTTPS endpoints still responded. The administrator's public IP had changed, and the AWS security group allows 6443 only from the administrator address. Access returned after the rule was updated.

Lesson: when `kubectl-aws` times out but the applications respond, check the administrator IP rule first. See the runbook [Update the Administrator IP for Cluster Access](guides/aws/admin-ip-update.md).

### SQL Statement Logging

- vocabulary-api `app/core/config.py` now creates the engine with `echo=False`. Statement logging had written every query and its parameters, including user identifiers, to the production logs.
- Commit `cb7fe1d`, merged into `develop` and promoted to `main` at `e1ff01a`.

### Vocabulary API 0.0.4

- Built from a `git archive` export of `e1ff01a`, so ignored local files cannot enter the image.
- `org.opencontainers.image.revision` is set to the full commit, without the `-dirty` suffix carried by 0.0.2 and 0.0.3.
- Checked before the push: it runs as `appuser`, contains no `.env` file, and `app.main` imports.
- Before applying, `kubectl-aws diff -k` showed only the image tag change.
- The rollout completed, `/docs` returned HTTP 200, and the startup logs contained no SQL statements.
- Rollback: set the tag back to `0.0.3` in `base/vocabulary/api/deployment.yaml` and apply again.

### Registry Garbage Collection

- A dry-run (`registry garbage-collect --dry-run`) found 36 blobs marked and 12 blobs eligible for deletion, about 0.4 MB of the 174.7 MB in use.
- The tags deleted on 2026-11-07 shared almost all their layers with the kept tags.
- The real collection needs a read-only window and two restarts, so it was not run. Revisit it after removing more tags. The candidates are vocabulary-api 0.0.2 and 0.0.3, which carry `-dirty` labels.

### Git Workflow

After a `feature/*` or `docs/*` branch is merged and promoted to `main`, it is deleted locally and on the remote, and `develop` is kept equal to `main`. All four repositories follow this pattern. The only exception is `new_sidebar` in my-vocabulary, which was kept deliberately.

### Current Versions

| Component | Version |
|---|---|
| vocabulary-app | 0.0.5 |
| vocabulary-api | 0.0.4 |

---

## 2026-11-13 — Vocabulary API 0.0.5: user_categories Table Rename

### Objective

Close vocabulary-api#5: fix the misspelled table name `user_cotegories` without losing the user/category links. The API creates tables with `create_all` and has no migration tool, so a new image alone would have created an empty `user_categories` table.

### Cluster Access

`kubectl-aws` timed out again while the public endpoints responded. The administrator IP had changed, and the rule was updated following the [admin IP runbook](guides/aws/admin-ip-update.md).

### Code

- vocabulary-api `CategoryModel.py` now declares `__tablename__ = "user_categories"`.
- `scripts/sql/0001_rename_user_categories.sql` renames the table and its primary key, foreign key and NOT NULL constraints in one transaction. PostgreSQL 18 names NOT NULL constraints after the table, so they are renamed too, and the result matches a fresh `create_all`.
- `.gitignore` had ignored `scripts/*` since the first commit; `scripts/sql/` is now allowed so migrations are versioned.
- Validated on a throwaway local PostgreSQL 18: the schema was created with the old model, the script ran, and `create_all` with the new model created no extra table.
- vocabulary-api PR #6 (to `develop`) and PR #7 (to `main`, merge `3c9675c`).

### Deployment

1. Backup with `pg_dump -Fc` of the `vocabulary` database, stored outside the repositories under `~/backups/vocabulary/` with mode 600. The dump was checked with `pg_restore -l`.
2. Before the rename: 3 rows. A checksum of all `(user_id, category_id)` pairs was recorded.
3. `vocabulary-api` scaled to 0.
4. The script ran with `ON_ERROR_STOP=1` and committed.
5. After the rename: 3 rows with the same checksum. Only `user_categories` exists.
6. Image `vocabulary-api:0.0.5`, built from a `git archive` export of `3c9675c`, revision label set. Before the push: it runs as `appuser`, has no `.env` file, and the model uses `user_categories`. It also ships the circular import fix from vocabulary-api#1.
7. `kubectl-aws diff -k overlays/aws/vocabulary` showed only the tag change. `apply -k` restored 1 replica with 0.0.5.

The API was down for about 30 seconds. After the rollout, `/docs` returned HTTP 200, a protected category route returned HTTP 401 without a token, and the startup logs were clean.

### Rollback

Rolling back to 0.0.4 alone is not safe: it would create an empty `user_cotegories` table. Scale the API to 0, reverse the renames (or restore the backup), then set the tag back to `0.0.4`.

### Current Versions

| Component | Version |
|---|---|
| vocabulary-app | 0.0.5 |
| vocabulary-api | 0.0.5 |

---

## 2026-11-13 — Keycloak Client for the Mobile App

### Objective

Close cloud-native-lab#11: give the Android app its own public client in the `Vocabulary` realm instead of reusing `vocabulary-app`.

### Changes

- Created `vocabulary-mobile`: public, standard flow only, PKCE S256, no direct access grants, redirect URI `com.alexsandro.vocabulary://oauth/callback`.
- Added the `aud-vocabulary-api-admin` audience mapper, the same as `vocabulary-app`. Without it, introspection by `vocabulary-api-admin` fails and the API returns 401.
- An example access token for `vocabulary-mobile` has `azp = vocabulary-mobile` and `aud = [vocabulary-api-admin, account]`, the same audience as `vocabulary-app`.
- A full export of `vocabulary-app` taken before the change was identical to one taken after it.
- Documented in [Keycloak Clients for the Vocabulary Realm](guides/keycloak/vocabulary-clients.md).

### Administrator Access

The bootstrap password in the Keycloak Secret no longer works, because the administrator password was changed earlier. The administrator logged in to `kcadm.sh` interactively inside the pod, so the password never left the terminal. The stored session was deleted from the pod when the work was finished.

### Pending

A real login from the app, with the API accepting the token, will be tested in vocabulary-mobile#8.

---

## 2026-11-30 — Portfolio3d Deployment at nst.art.br

### Objective

Close cloud-native-lab#16: deploy the Portfolio3d site (`A1exsandro/portfolio3d`) to the AWS K3s cluster at the apex domain `nst.art.br`.

### Changes

- Added `platform/kubernetes/base/portfolio3d`: namespace `portfolio3d`, Deployment and ClusterIP Service. The Deployment follows `vocabulary-app`: non-root UID 101, all capabilities dropped, HTTP probes, 200m CPU and 128Mi memory limits.
- Added `platform/kubernetes/overlays/aws/portfolio3d`: Traefik Ingress for `nst.art.br` with TLS secret `portfolio3d-tls` issued by `letsencrypt-prod`.
- The image `registry.nst.art.br/portfolio3d:0.1.0` was built from portfolio3d commit `fa09da8` (portfolio3d#1, non-root Nginx image) with an OCI revision label.
- `registry-pull-credentials` was copied from the `vocabulary` namespace into `portfolio3d` by the administrator. It is not stored in the repository.

### Validation

- Rollout completed with 1 replica, and no errors in the Nginx logs.
- The certificate was issued in about 30 seconds by Let's Encrypt (`CN = nst.art.br`, expires 2027-02-28).
- `https://nst.art.br/`, an unknown SPA route and `/desktop_pc/scene.gltf` returned HTTP 200, with the `X-Frame-Options`, `X-Content-Type-Options` and `Referrer-Policy` headers.

### Notes

- `www.nst.art.br` has no DNS record and is out of scope for now.
- Plain HTTP is served without a redirect to HTTPS, the same as the other Ingresses in the cluster.

### Current Versions

| Component | Version |
|---|---|
| portfolio3d | 0.1.0 |

---

## 2026-11-30 — Cluster-wide HTTP to HTTPS Redirect

### Objective

Close cloud-native-lab#19: every public host served plain HTTP without a redirect. Make HTTPS the cluster-wide default instead of adding annotations to each Ingress.

### Changes

- Added `platform/kubernetes/platform/traefik/`: a K3s `HelmChartConfig` for `kube-system/traefik` that sets `ports.web.http.redirections.entryPoint` to `websecure`, scheme `https`, permanent. The values key was checked against the bundled chart (40.1.x); Traefik is 3.7.13.
- Applied with `kubectl-aws apply -k platform/kubernetes/platform/traefik`. K3s re-ran `helm-install-traefik` and Traefik rolled out with the `--entryPoints.web.http.redirections.entryPoint.*` arguments. The rollout replaced the single Traefik pod, with a short interruption.
- Documented the default in `docs/architecture.md`.

### Validation

- All six hosts (`nst.art.br`, `vocabulary.nst.art.br`, `api.vocabulary.nst.art.br`, `keycloak.nst.art.br`, `registry.nst.art.br`, `s3.nst.art.br`) answer `http://` with 301 to the same `https://` URL, keeping path and query. HTTPS status codes are unchanged.
- A forced renewal of `portfolio3d-tls` succeeded, but Let's Encrypt reused the cached authorization, so it did not prove HTTP-01.
- A fresh HTTP-01 challenge was then run with a temporary Let's Encrypt **staging** Issuer (new ACME account) and a test Certificate for `nst.art.br`: the domain was verified through the redirect. The temporary Issuer, Certificate and Secrets were deleted.

### Rollback

`kubectl-aws delete -k platform/kubernetes/platform/traefik`; K3s redeploys Traefik with the default values.

---

## 2026-11-30 — Documentation Aligned with the Running Platform

### Objective

Close cloud-native-lab#25: the README, roadmap and architecture still described the original Oracle Cloud plan (RKE2, MetalLB, Longhorn, Vault), while the platform runs on AWS with K3s.

### Changes

- ADR-0012 records the running platform: AWS `us-east-2`, single-node K3s, Traefik, cert-manager, local-path, in-cluster PostgreSQL, Keycloak, MinIO and registry. It lists which original components were dropped and which moved to later milestones.
- ADR-0002 to ADR-0006 (OCI) are marked as superseded; ADR-0007, 0008, 0009 and 0011 carry a dated note pointing to ADR-0012. Their content was not rewritten.
- `docs/decisions.md` lists all twelve ADRs with date, reason and status.
- `docs/roadmap.md` follows the GitHub milestones v0.1 Foundation → v0.5 Observability, tracked on the public project board.
- `docs/architecture.md` and `README.md` describe the running platform, with Mermaid diagrams, the current versus planned stack, and the Decision Log.

### Verified Facts Used in the Docs

- Encrypted root volume and IMDSv2 required, from the Terraform code.
- Security Group: 80/443 public, 22 and 6443 restricted to the administrator CIDR.
- Only the application containers run as non-root with all capabilities dropped; platform services are scheduled for the same hardening in v0.4.
- No IPs, account IDs or credentials are included.

---

## 2026-11-30 — Terraform State Consolidated with an Encrypted Off-site Backup

### Objective

Close cloud-native-lab#10: the AWS Terraform state and tfvars existed only in an older clone, in one copy, with mode `664`, and `admin_cidr` had drifted.

### Constraint

A remote S3 backend was proposed and rejected: this study project adds **no AWS cost**, not even cents. Recorded in ADR-0013.

### Changes

- Moved `terraform.tfstate`, its backup and `terraform.tfvars` to `infrastructure/terraform/environments/aws` in the workspace clone, mode `600`, git-ignored. `terraform init` found the 12 managed resources.
- The first `plan` showed one in-place change on the Security Group: `admin_cidr` in tfvars no longer matched the 22/6443 rules edited in the console. The values were compared without printing them; the AWS rules matched the current administrator IP, so tfvars was aligned with them.
- `terraform plan`: **No changes**.
- Added `scripts/terraform-state-backup.sh`: encrypts state and tfvars with `gpg --symmetric` (AES-256), verifies each file decrypts to the original, then commits and pushes to the private repository `cloud-native-lab-backups`, whose `.gitignore` rejects anything that is not `*.gpg`. The passphrase is a local file with mode `600`, also kept in a password manager.
- First backup pushed. A fresh clone of the backup repository decrypted to files identical to the originals.
- The older clone's state files (including the `sa-east-1` ones) and tfvars were moved to a local archive with mode `700`; that clone can no longer apply.
- ADR-0013, runbook `guides/aws/admin-ip-update.md` (single working directory, backup after every apply), README, roadmap and architecture updated for the zero-cost approach.

### `sa-east-1` Check (2026-12-03)

The archived `sa-east-1` state listed 10 network resources (VPC, subnets, Internet Gateway, routes, Security Group). An organization SCP denies the region to the Terraform user, so the administrator checked it from the AWS console: **no resources remain in `sa-east-1`**. The archived state files are kept only for history.
- Related: #24 (EBS snapshots) was closed as not planned because snapshots have a storage cost; #23 was rescoped to encrypted off-site copies.

---

## 2026-12-03 — Automated PostgreSQL Backups with Encrypted Off-site Copies

### Objective

Close cloud-native-lab#23: the `vocabulary` and `keycloak` databases had only one manual dump, and every byte lived on the node's single disk.

### Changes

- New `base/postgresql-backup` and `overlays/aws/postgresql-backup`, kept separate from `base/postgresql` so they never touch the StatefulSet or its credentials: a 1 GiB local-path PVC, a ConfigMap with the backup script, and `CronJob/postgresql-backup` (daily 03:00 America/Cuiaba, `concurrencyPolicy: Forbid`, 7-day retention). The job runs as UID 999 with a read-only root filesystem and all capabilities dropped.
- The first manual run failed with `password authentication failed for user "postgres_admin"`: the admin password in `postgresql-credentials` no longer matches the database, as with Keycloak's bootstrap password. Instead of touching production credentials, a dedicated **`backup_user`** role was created (`LOGIN`, `pg_read_all_data`, no superuser), with a generated password sent through standard input and stored as `Secret/postgresql-backup-credentials` from a git-ignored file.
- Second run: `vocabulary` 19,549 bytes and `keycloak` 262,683 bytes, both verified with `pg_restore --list`.
- `scripts/postgresql-backup-offsite.sh`: streams `pg_dump` from the pod into `gpg` (AES-256), verifies the checksum and that `pg_restore` (PostgreSQL 18 in a local container with no network) reads the archive, then pushes to the private backup repository. Verifying through `kubectl exec` with standard input dropped the connection on the larger dump, hence the local container.
- `scripts/postgresql-restore-test.sh`: restores each database into a throwaway local container and compares the exact row count of every table with production.

### Validation

- Off-site backup `postgresql/20261203T230007Z` pushed.
- Restore test: `vocabulary` 9 tables / 78 rows and `keycloak` 101 tables / 1,682 rows, identical to production. The temporary container was removed.

### Notes

- MinIO buckets hold about 3 MB (54 objects); they fit the same approach and are a follow-up.
- Runbook: `docs/guides/postgresql/backup-restore.md`.
- Found while working: the admin password in `postgresql-credentials` is stale. It is not used by any running workload, but rebuilding PostgreSQL from that Secret would set a different password than the one in use today.

---

## 2026-12-03 — Encrypted Off-site Backup of MinIO Buckets

### Objective

Close cloud-native-lab#35: the Vocabulary media (`vocabulary-audio`, `vocabulary-images`) existed only on the node's disk.

### Changes

- MinIO policy `backup-readonly` (`ListBucket`, `GetBucketLocation`, `GetObject` on the two buckets), versioned in `platform/kubernetes/overlays/aws/minio/policies/`, and user `backup-reader` attached to it. The admin steps used the root credentials read from the in-cluster Secret into an `mc` environment alias, never printed or saved. The saved `mc` aliases were not used: some point to `127.0.0.1:9000` or to other environments.
- A write through `backup-reader` is refused (*Insufficient permissions*).
- `scripts/minio-backup-offsite.sh`: mirrors each bucket into `/dev/shm`, checks object count and bytes against the server listing, packs and encrypts with `gpg` (AES-256), verifies the archive, and pushes to the private backup repository. Refuses buckets above 100 MiB.
- `scripts/minio-restore-test.sh`: restores the archives into a throwaway local MinIO (the cluster's image, bound to `127.0.0.1`) and compares every object's key, size and ETag with production.

### Validation

- Backup `minio/20261203T230652Z`: `vocabulary-audio` 44 objects / 967,680 bytes, `vocabulary-images` 10 objects / 1,705,934 bytes.
- Restore test: keys, sizes and ETags identical to production for all 54 objects. The temporary container and RAM staging were removed.

### Notes

- Runbook: `docs/guides/minio/backup-restore.md`.
- With #23, every piece of application data now has a verified, encrypted off-site copy, at zero additional AWS cost.

---

## 2026-12-03 — Right-sized Resource Requests

### Objective

Close cloud-native-lab#26: workloads reserved 1250m (62%) of the node's 2 CPUs while using about 15m in total, which would block Argo CD and monitoring from being scheduled in v0.3 and v0.5.

### Changes

| Workload | CPU request | Memory request | Measured before |
|---|---|---|---|
| PostgreSQL | 250m → 100m | 256Mi | 1m / 72Mi |
| Keycloak | 250m → 100m | 512Mi → 640Mi | 2m / 581Mi |
| MinIO | 250m → 50m | 512Mi → 384Mi | 1m / 247Mi |
| Registry | 100m → 25m | 128Mi → 64Mi | 1m / 29Mi |
| vocabulary-api | 100m → 50m | 256Mi → 160Mi | 2m / 90Mi |
| vocabulary-app | 50m → 10m | 64Mi → 32Mi | 1m / 2Mi |
| portfolio3d | 50m → 10m | 64Mi → 32Mi | 1m / 2Mi |

- Limits were not changed. Keycloak's memory request went **up**: it used more than it requested, which made it a likely eviction candidate under memory pressure.
- The measurement is a single `kubectl top` sample: metrics-server keeps no history. Memory values keep headroom for that reason.

### Applying without the Secret source files

Before the change, a server-side diff confirmed that the seven live workloads matched Git exactly. The Secret source files of the PostgreSQL, Keycloak, MinIO and registry overlays only exist in an older clone outside the workspace, so `apply -k` could not run from here. The overlays were rendered in a scratch copy with placeholder Secret files, and only the Deployments and StatefulSets were applied, one at a time, waiting for each rollout. No Secret was touched.

Order and rollout times: portfolio3d, vocabulary-app (12 s), registry (14 s), vocabulary-api (23 s), MinIO (13 s), PostgreSQL (3 s), Keycloak (62 s).

### Validation

- Node allocation: CPU 1250m (62%) → **545m (27%)**, memory 1932Mi (24%) → 1708Mi (21%).
- All pods running, no restarts or OOM kills; a second server-side diff showed no drift.
- Frontend, API docs, Keycloak realm, portfolio and MinIO health returned HTTP 200; the registry returned the expected 401.

### Lesson

vocabulary-api restarted before PostgreSQL, and its SQLAlchemy engine has no `pool_pre_ping`: the connection pooled at start-up pointed to the old PostgreSQL pod, so the first request would have failed. The API was restarted again, and a fresh connection to `vocabulary` was confirmed in `pg_stat_activity`. When several workloads restart, restart PostgreSQL before its clients.

---

## 2026-12-03 — Registry Cleanup and Garbage Collection

### Objective

Close cloud-native-lab#6: remove `vocabulary-api` 0.0.2 and 0.0.3, which carry `-dirty` revision labels and cannot be rebuilt from Git, and reclaim their layers.

### Checks Before Deletion

- Production runs `vocabulary-api:0.0.5`; 0.0.4 stays as the rollback target (it requires reversing the `user_categories` rename first, see 2026-11-13).
- No pod or manifest referenced 0.0.2 or 0.0.3. Only two old ReplicaSets with zero replicas did; `kubectl rollout undo` to them is no longer possible, which is intended.
- All eight tags had distinct digests, so deleting 0.0.2 and 0.0.3 by digest could not remove a kept tag.

### Changes

- Deleted `vocabulary-api` 0.0.2 and 0.0.3 by digest through the Registry API (HTTP 202 each).
- Garbage-collection dry-run: 44 blobs marked, 18 eligible, about 0.7 MB. The large layers are shared with 0.0.4 and 0.0.5.
- Ran the collection with the registry in read-only mode (`REGISTRY_STORAGE_MAINTENANCE_READONLY`), then removed the variable, with two short restarts. The live Deployment matches Git again.
- Credentials were read from the pull Secret into a temporary `netrc` file (mode 600), never printed, and deleted afterwards.
- New runbook: `docs/guides/registry/cleanup.md`.

### Result

| | Before | After |
|---|---|---|
| Tags | 8 | 6 |
| Disk usage | 187,720 KiB | 187,136 KiB |

Remaining tags: `minio-community:7aac2a2`, `portfolio3d:0.1.0`, `vocabulary-api` 0.0.4 and 0.0.5, `vocabulary-app` 0.0.4 and 0.0.5.

### Validation

- Every manifest and blob of the six remaining tags returned HTTP 200.
- A temporary pod pulled `vocabulary-api:0.0.4` with `imagePullPolicy: Always` and exited successfully; it was then deleted.

### Note

The space gain is small because the deleted tags shared almost all layers with the kept ones. The value of this change is a registry where every tag can be traced to a Git commit, and a tested procedure for future cleanups.

---

## 2026-12-03 — v0.2 Kick-off: Secret Scanning and Shell Lint

### Decisions for v0.2

Recorded in cloud-native-lab#45 (ADR-0014 to follow): CI pushes images with a dedicated `ci-push` registry user from a protected `release` environment, only on release tags; images are signed with cosign keyless (GitHub OIDC). Nine issues were opened across cloud-native-lab, vocabulary-api, my-vocabulary and portfolio3d. All four repositories are public, so GitHub-hosted runners are free.

### Changes (cloud-native-lab#42)

- First workflow, `.github/workflows/security.yml`, on pull requests and pushes to `develop` and `main`:
  - **gitleaks** v8.30.1 over the full history (`fetch-depth: 0`) with `--redact`, so a finding's value never reaches the public log.
  - **shellcheck** v0.12.0 on every tracked `*.sh`.
- Actions pinned by commit SHA, tool images by digest; `contents: read` only; `persist-credentials: false`; tools run with `--network none`.
- `automation/github-actions/README.md` now lists the workflows and the rules they follow.

### Findings

- gitleaks: no leaks in 120 commits (76 without merges).
- shellcheck: seven notes, all intentional. Each now has an inline `disable` with its reason: variables that must expand inside the pod (`SC2016`), the literal `$6$` hash prefix (`SC2016`), timestamp directory names (`SC2012`) and cleanup functions called by `trap` (`SC2329`).

### Validation

- actionlint passed on the workflow.
- A throwaway local repository with a generated fake AWS key made gitleaks exit 1. The test ran outside this repository, so no fake credential entered the public history.

---

## 2026-12-03 — Kubernetes Manifest Validation in CI

### Objective

cloud-native-lab#43: every pull request proves that all manifests render and are valid before anything reaches the cluster.

### Changes

- `scripts/validate-kubernetes.sh`, used both locally and in CI:
  1. Copies only Git-tracked files into a temporary directory, so real Secret source files on a workstation are never read.
  2. Creates `placeholder` files for every path a `secretGenerator` expects.
  3. Renders all 11 entry points (`overlays/aws/*`, `overlays/local/*`, `platform/*`) with kustomize v5.8.3.
  4. Validates with **kubeconform** v0.8.0 in strict mode, with CRD schemas from the datreeio CRDs-catalog (ClusterIssuer, HelmChartConfig).
  5. Lints with **kube-linter** v0.8.3, default checks.
- `.github/workflows/kubernetes.yml` runs the script on every pull request and push to `develop` and `main`. It has no path filter on purpose: the job takes seconds, and a path-filtered workflow cannot be a required check in #46.
- Tool images pinned by digest; only kubeconform has network access, to download schemas.

### Findings and how they were handled

| Finding | Objects | Handling |
|---|---|---|
| Probes use port 9000, not declared | Keycloak | **Fixed**: `management` container port 9000 declared |
| Root filesystem not read-only | 7 workloads | Annotated exception, hardening tracked in #50 (v0.4) |
| May run as root | Keycloak, MinIO, PostgreSQL, registry | Annotated exception, hardening tracked in #50 (v0.4) |
| `ttlSecondsAfterFinished` with history limits | postgresql-backup CronJob | Annotated exception: the TTL cleans up manual runs created with `kubectl create job --from` |
| No resource requests | cert-manager (upstream) | Vendored upstream manifest excluded from lint |

Exceptions are `ignore-check.kube-linter.io/<check>` annotations with a reason, on each object, so a new workload is always checked in full. `addAllBuiltIn` was tried first and rejected: checks such as three replicas or node affinity do not fit a single-node lab.

kubeconform skips `CustomResourceDefinition` objects (no schema is published; the only ones are cert-manager's vendored CRDs).

### Limitation

kubeconform publishes schemas up to Kubernetes 1.34, while the cluster runs 1.36. A field added after 1.34 would be reported as unknown; the version is a single variable in the script.

### Validation

- Current manifests: 100 resources, 94 valid and 6 CRDs skipped; no lint errors.
- Negative test: an invalid `replicas: "one"` made the script exit 1; the file was restored.
- Server-side diff of the eight AWS workloads against the cluster: only the new annotations and Keycloak's port.

---

## 2026-12-03 — Terraform Checks in CI

### Objective

cloud-native-lab#44: Terraform changes are formatted, valid and scanned before review, without cloud credentials and without touching the state.

### Changes

- `scripts/validate-terraform.sh`, used locally and in `.github/workflows/terraform.yml`. It works on a copy of the files Git tracks or would track, so the local `terraform.tfstate`, `terraform.tfvars` and `.terraform` directory are never read or changed:
  1. `terraform fmt -check -recursive` on the whole `infrastructure/terraform` tree.
  2. `terraform init -backend=false` and `terraform validate` on `environments/aws`.
  3. **tflint** v0.66.0 with the `terraform` recommended preset and the AWS ruleset v0.50.0 (`.tflint.hcl`).
  4. **Trivy** v0.77.0 misconfiguration scan on `environments/aws`; HIGH and CRITICAL fail.
- Tool images pinned by digest. The workflow passes the read-only `GITHUB_TOKEN` only so tflint can download its plugin without rate limits.
- Decision on the Oracle Cloud stacks (`bootstrap/compartment`, `environments/always-free`, `modules/`): marked **archived** in `infrastructure/terraform/README.md`, which still described OCI as the target. They get the formatting check only; validating or scanning code that is never applied would add noise.
- `validate-kubernetes.sh` now also copies new files that are not git-ignored, so a new manifest can be checked before its first commit. Ignored files (state, tfvars, Secret sources) are still never copied.

### Findings

| Finding | Severity | Handling |
|---|---|---|
| AWS-0164: public subnet assigns public IPs | HIGH | Accepted: single public node by design; a private subnet needs a paid NAT Gateway |
| AWS-0104: unrestricted egress | CRITICAL | Accepted: the node must reach registries, Let's Encrypt and updates; in-cluster egress control comes with NetworkPolicies in v0.4 |
| AWS-0178: no VPC Flow Logs | MEDIUM | Not blocking; Flow Logs to CloudWatch would add cost |

The two accepted findings are in `.trivyignore.yaml`, each with a statement. tflint and `terraform validate` reported nothing.

### Validation

- All checks pass on the current code.
- Negative tests with a temporary file (removed afterwards): a badly indented resource failed `terraform fmt`; once formatted, an SSH rule open to `0.0.0.0/0` failed Trivy with AWS-0107.
- SARIF upload to GitHub code scanning was left out for now: the findings are in the job log, and the job fails on them.

---

## 2026-12-03 — ADR-0014: Image Supply Chain and the `ci-push` Registry User

### Objective

cloud-native-lab#45: record how CI publishes and signs images, and prepare the registry and GitHub for the application pipelines (vocabulary-api#23, my-vocabulary#2, portfolio3d#7).

### Decision

[ADR-0014](adr/0014-image-supply-chain.md): a dedicated htpasswd user `ci-push`, its password in a protected GitHub environment `release` (owner approval, `v*` tags only), Trivy scan, SBOM attestation and cosign keyless signing with GitHub OIDC. Alternatives rejected: reusing `registry-admin`, a manual GHCR copy step (kept as fallback), a token server, and a long-lived cosign key.

### Registry

- Before: one user, `registry-admin`, used by the workstation and by the cluster's pull Secrets. The htpasswd source file (git-ignored, mode `600`) matched `Secret/registry-auth` by sha256.
- A random password was written to a mode `600` file; a bcrypt line for `ci-push` was generated in a network-less `httpd` container from standard input and appended. The `registry-admin` line was verified unchanged.
- `Secret/registry-auth` was updated from the file and the registry restarted. The cluster and the source file match again.
- Checks: `ci-push` → HTTP 200, wrong password → 401; a temporary pod pulled `vocabulary-api:0.0.4` with `registry-admin` (`imagePullPolicy: Always`).

### GitHub

- Environment `release` in vocabulary-api, my-vocabulary and portfolio3d: required reviewer (owner), deployment policy limited to `v*` tags, secrets `REGISTRY_USERNAME` and `REGISTRY_PASSWORD` (sent from the file through standard input).
- Free: environments with required reviewers are available for public repositories.

### Notes

- Runbook for creation, verification, rotation and revocation: `docs/guides/registry/ci-push-user.md`.
- Known risk (ADR-0014): htpasswd has no per-user authorization. Mitigated by the approval gate, tag-only trigger and, in v0.4, Kyverno signature verification.

---

## 2026-12-14 — Contributing Guide

### Objective

cloud-native-lab#57: `CONTRIBUTING.md` and `CODE_OF_CONDUCT.md` were empty, and the README linked to the blank `CONTRIBUTING.md`.

### Changes

- `CONTRIBUTING.md` now describes the real workflow (issue first, `feature/*` → `develop` → `main`, Conventional Commits, ADRs, journal, no secrets) and links to `docs/conventions.md`.
- `CODE_OF_CONDUCT.md` was removed: an empty file in a personal project added nothing.
- GitHub metadata was updated on the same day: the repository description now says AWS and K3s instead of the old Oracle Cloud and RKE2, and topics were added.

---

## 2026-12-04 — First Signed Release: vocabulary-api 0.0.6

- vocabulary-api#23 added the CI and release workflows defined in [ADR-0014](adr/0014-image-supply-chain.md).
- Tag `v0.0.6` (commit `9dca42f`), approved in the `release` environment, produced `vocabulary-api@sha256:daf5ce53…`: scanned by Trivy, pushed as `ci-push`, signed with cosign keyless and carrying an SPDX SBOM attestation.
- Verified from the workstation: signature and attestation valid for the workflow identity; a different identity was rejected.
- **Not deployed.** Production stays on 0.0.5 until the database schema is checked against the grammar features included in 0.0.6.

---

## 2026-12-14 — portfolio3d 0.1.1: Blank Page without WebGL

### Problem

https://nst.art.br rendered an empty page in a browser without WebGL. The server was healthy (HTTP 200). The browser had disabled WebGL after repeated GPU process crashes, each three.js canvas threw, and without an error boundary React unmounted the whole page (portfolio3d#8).

### Change

- portfolio3d 0.1.1 (commit `d05bb2b`): an error boundary around each canvas; technology icons fall back to images.
- Image built by hand, because the portfolio3d release pipeline (portfolio3d#7) does not exist yet: `portfolio3d:0.1.1`, `sha256:80b39f8d…`, unsigned.
- Before applying, `kubectl-aws diff -k` showed only the image tag change.

### Validation

- Reproduced against production with Chromium and `--use-gl=disabled`: empty page on 0.1.0, full content on 0.1.1.
- With WebGL enabled, the 3D scene renders as before.
- Rollback: set the tag back to `0.1.0` and apply.

### Note

`kubectl-aws` timed out at first because the administrator IP had changed; it worked again after the [IP update runbook](guides/aws/admin-ip-update.md).

---

## 2026-12-14 — portfolio3d 0.1.2: First Signed Image in Production

### Changes

- portfolio3d#7 added the CI and release workflows from [ADR-0014](adr/0014-image-supply-chain.md), following vocabulary-api, plus a smoke test that opens the site in headless Chrome without WebGL. It fails on 0.1.0, which had the blank page bug, and passes on 0.1.1.
- Tag `v0.1.2` (commit `b1f8266`), approved in the `release` environment, produced `portfolio3d@sha256:e1530e57…`, scanned, signed with cosign keyless and carrying an SPDX SBOM attestation.
- Deployed to the cluster. The site content is the same as 0.1.1. This is the first signed image running in production.

### Validation

- Signature and SBOM attestation valid for the workflow identity; a different identity was rejected.
- `kubectl-aws diff -k` showed only the image tag change; the running pod uses the signed digest.
- https://nst.art.br returns HTTP 200 and renders its content without WebGL.

### Note

A Vercel integration connected to the portfolio3d repository reports a failed deployment on every commit, including commits from before this change. It is not part of this platform.

---

## 2026-12-14 — vocabulary-app 0.0.6: Signed Frontend in Production

### Changes

- my-vocabulary#2 added the CI and release workflows from [ADR-0014](adr/0014-image-supply-chain.md). All three deployable applications now have a signed release pipeline.
- The public `VITE_*` settings moved from an untracked `.env.production` to build arguments in the Dockerfile. A build in CI would otherwise have succeeded and produced an app that fails in the browser. The smoke test now checks that the API and Keycloak URLs are in the bundle.
- Tag `v0.0.6` (commit `3a3fbf2`), approved in the `release` environment, produced `vocabulary-app@sha256:a9fdb20c…`, scanned, signed with cosign keyless and carrying an SPDX SBOM attestation.
- Deployed by applying only the `vocabulary-app` Deployment. The API stays on 0.0.5.

### Validation

- The built site files are byte-identical to 0.0.5, so users see no change.
- Signature and SBOM attestation valid for the workflow identity; a different identity was rejected.
- The running pod uses the signed digest. The app opens and redirects to the Keycloak login page. Signing in was not tested.
- Rollback: set the tag back to `0.0.5` and apply the Deployment.

---

## 2026-12-14 — Required CI Checks and Protected Branches

### Changes

- Rulesets `main`, `develop` and `release tags` created in cloud-native-lab, vocabulary-api, my-vocabulary and portfolio3d (#46), without bypass. The rules and required checks are listed in [CONTRIBUTING.md](../CONTRIBUTING.md#branch-and-tag-rules).
- Difference from the issue: `develop` requires the checks but not a pull request, so it can still be fast-forwarded to `main` after a release.
- my-vocabulary: the default GitHub Actions token changed from write to read-only and can no longer approve pull requests, as in the other repositories.

### Validation

- A direct push of an empty commit without CI to `develop` in cloud-native-lab was rejected (`GH013`, 4 of 4 required status checks expected).
- The effective rules of `main` and `develop` were read back from the GitHub API in the four repositories.
- Not tested live: moving or deleting a release tag, and rejected pushes in the other three repositories.

---

## 2026-12-17 — vocabulary-api 0.0.7: Signed API in Production

### Changes

- vocabulary-api#22 enabled `pool_pre_ping` on the database engine. The API now replaces dead pooled connections after a PostgreSQL restart, instead of failing with a 500 until restarted by hand, as seen on 2026-12-03 (#26).
- Tag `v0.0.7` (commit `4e71f8c`), approved in the `release` environment, produced `vocabulary-api@sha256:a4c5af71…`, scanned, signed with cosign keyless and carrying an SPDX SBOM attestation. It is the first signed API image in production; 0.0.6 was signed but never deployed.
- 0.0.7 also brings the grammar forms of 0.0.6 (vocabulary-api#15, #16). No manual SQL: on startup `create_all` added `word_forms` and `word_grammar_status`, and the seed added the `numerais` grammar class.
- A manual `postgresql-backup` job ran before the deploy. The Deployment was applied with the `vocabulary` overlay; the diff against the cluster was only the image tag.

### Validation

- Before the fix, a local test reproduced the failure (`InterfaceError` on the first query after a PostgreSQL restart); with `pool_pre_ping` the query succeeds.
- Signature and SBOM attestation valid for the workflow identity. Verifying needs cosign v3: CI signs with v3.1.5, and cosign v2 reports "no signatures found".
- The running pod uses the signed digest, with no restarts. `/docs` returns 200, protected endpoints return 401 without a token, the two new tables exist and the word count is unchanged.
- Signed in on the web app, listed the words and created a new one.
- Rollback: set the tag back to `0.0.5` and apply the Deployment. The new tables and the `numerais` class can stay; 0.0.5 does not use them.

---

## 2026-12-17 — vocabulary-api 0.0.8: Spanish as a Second Study Language

### Changes

- vocabulary-api#8 added nullable `spanish` and `spanish_audio_key` columns to `words`, `phrases` and `texts`. `spanish` has the same name as in vocabulary-mobile (migration 2); `spanish_audio_key` exists only in the API.
- The columns are added on startup by `run_migrations()` with `ADD COLUMN IF NOT EXISTS`, the pattern already used for `words.owner_user_id`, so the deploy needed no manual SQL.
- Spanish audio uses a Spain voice (gTTS `es`/`es`) and is generated only when there is Spanish text.
- On edit, leaving `spanish` out keeps the stored value, so the current web, which does not send it yet, cannot erase it. The flags on the web cards come with my-vocabulary#1.
- Tag `v0.0.8` (commit `b919639`), approved in the `release` environment, produced `vocabulary-api@sha256:9f019034…`, scanned, signed and carrying an SPDX SBOM attestation. A manual `postgresql-backup` job ran before the deploy.

### Validation

- Signature valid for the workflow identity (cosign v3).
- The running pod uses the signed digest, with no restarts. The six columns exist, the OpenAPI schemas expose `spanish`, and the row counts are unchanged (12 words, 36 phrases, 3 texts).
- On the web app, the word "eyes" was edited to "eye" and saved, so an edit without `spanish` still works.
- Rollback: set the tag back to `0.0.7` and apply the Deployment. The new columns can stay; 0.0.7 ignores them.

---

## 2026-12-17 — vocabulary-app 0.0.7: Language Flags with Spanish

### Changes

- my-vocabulary#1 replaced the eye icon on word and text cards with the language flags of vocabulary-mobile (US, Spain, Brazil). A flag switches the text the card shows; flags without text are disabled. The listen buttons play the shown language: the API audio for English and Spanish (vocabulary-api 0.0.8), and the browser voice for Portuguese when the browser has one.
- The flags are inline SVG, because Windows browsers show letters instead of flag emojis.
- Words and texts got an optional Spanish field; words are now edited in a modal instead of a browser prompt.
- The release workflow requires the tag to match `package.json`, so the version was set to 0.0.7 in a separate PR (my-vocabulary#7) before tagging.
- Tag `v0.0.7` (commit `f89617e`), approved in the `release` environment, produced `vocabulary-app@sha256:7323f003…`, scanned, signed and carrying an SPDX SBOM attestation. Only the frontend changed, so no database backup was needed.

### Validation

- Before the release, the cards were tested on a local dev server against the production API. The production API allows CORS only from its domain, so the local server forwarded `/api` through a temporary Vite proxy on port 8081, which Keycloak already accepts as a redirect URI. Nothing in the cluster was changed for the test.
- Signature valid for the workflow identity (cosign v3). The running pod uses the signed digest, with no restarts, and the served bundle contains the new cards and the production API and Keycloak URLs.
- Tested on https://vocabulary.nst.art.br after the deploy.
- Rollback: set the tag back to `0.0.6` and apply the Deployment.

---

## 2026-12-17 — vocabulary-api 0.0.9: The User's Own AI and Spanish from OpenRouter

### Changes

- Decision: keep OpenRouter as the server AI, since it works on the free tier, and add the user's own AI (ChatGPT or another, copy and paste, as vocabulary-mobile does) as a second option. vocabulary-api#29 was rewritten from "remove OpenRouter" to "add next to it", which also made the change non-breaking.
- `POST` and `PUT /api/vocabulary/word` accept optional `portuguese` and `phrases`. With them, the word is saved as sent and OpenRouter is not called; without them, nothing changes. Create and update now share one content resolver.
- The OpenRouter word and text prompts also ask for Spanish (Spain), saved with Spanish audio. A Spanish sent by the client wins; an answer without Spanish is still saved.
- Tag `v0.0.9` (commit `d048ca7`), approved in the `release` environment, produced `vocabulary-api@sha256:5ed25a83…`, signed and carrying an SPDX SBOM attestation. No database change; a manual `postgresql-backup` job ran before the deploy.

### Validation

- Before the release: unit tests, an end-to-end run on a throwaway PostgreSQL, and a real OpenRouter call with the free model, which returned the Spanish word, sentences and text.
- Signature valid (cosign v3). The running pod uses the signed digest, with no restarts; the OpenAPI schema exposes `portuguese` and `phrases` on word create and update.
- A word created on the web app with the app AI was saved with its Spanish and three Spanish sentences. Text generation with Spanish was not checked in production.
- Rollback: set the tag back to `0.0.8` and apply the Deployment.

---

## 2026-12-17 — vocabulary-app 0.0.8: Create with the App AI or the User's Own AI

### Changes

- my-vocabulary#5 added a selector to the New word modal: App AI (OpenRouter on the server, as before), Your AI (the user's own ChatGPT, copy and paste, as vocabulary-mobile does) and Manual. Your AI and Manual fill the same review form with English, Portuguese, Spanish and phrases, saved as sent through vocabulary-api 0.0.9, so OpenRouter is not called.
- With Your AI, the word can be typed in English, Spanish or Portuguese; its language is chosen with a flag or left to the AI. The answer brings the dictionary form in the three languages and 0, 1, 3, 5 or 10 phrases.
- Texts got a "Create with your AI" option whose answer fills the manual form in the three languages.
- The requests and the answer parsing were ported from vocabulary-mobile, so both apps ask the AI the same way. The app never connects to the AI and needs no key.
- Words created with Your AI or Manual have no grammar class: the web has no class picker on create.
- Version set to 0.0.8 in my-vocabulary#10. Tag `v0.0.8` (commit `e16cce7`), approved in the `release` environment, produced `vocabulary-app@sha256:005be563…`, scanned, signed and carrying an SPDX SBOM attestation. Only the frontend changed, so no database backup was needed.

### Validation

- Before the release, the flows were tested on the local dev server with the Vite proxy against the production API.
- Text generation with Spanish through OpenRouter (vocabulary-api 0.0.9) was confirmed in production by the user after that deploy: the text was saved with its Spanish and Spanish audio.
- Signature valid for the workflow identity (cosign v3). The running pod uses the signed digest, with no restarts, and the served bundle contains the own-AI requests and the production API and Keycloak URLs.
- Tested on https://vocabulary.nst.art.br after the deploy.
- Rollback: set the tag back to `0.0.7` and apply the Deployment.

---

## 2026-12-21 — Tutorial Site: lab-guide 0.1.0 at lab.nst.art.br

### Changes

- [ADR-0015](adr/0015-tutorial-site.md) (#78): a static tutorial site, Astro + Starlight, no backend, in the new repository `A1exsandro/cloud-native-lab-guide`.
- The guide repository started with the same conventions as the other applications: rulesets on `main`, `develop` and release tags, required CI checks, a `release` environment with the `ci-push` secrets, and Project #6.
- Release `v0.1.0` (commit `21bcac6`), approved by the owner, produced `lab-guide@sha256:12e9a2ed…`, scanned, signed with cosign keyless and carrying an SPDX SBOM attestation.
- New namespace `lab-guide` (#79): Deployment, Service and Ingress for `lab.nst.art.br` with a `letsencrypt-prod` certificate. The pull secret `registry-pull-credentials` was copied from the `portfolio3d` namespace inside the cluster; it is not in Git.
- The Deployment is **hardened from the start**, without kube-linter exceptions: read-only root filesystem with an in-memory `/tmp`, no service account token, `RuntimeDefault` seccomp, non-root user and group 101, all capabilities dropped. New workloads follow the v0.4 target instead of adding to #50.

### Validation

- Signature and SBOM attestation valid for the workflow identity; a different identity was rejected.
- `kubectl-aws diff -k` showed only new objects, all in the `lab-guide` namespace. The pod runs the signed digest, ready, with no restarts.
- https://lab.nst.art.br: pages 200, unknown path 404, HTTP redirected to HTTPS, Let's Encrypt certificate, security headers, diagram in the HTML. The pod uses about 2m CPU and 2Mi memory.

---

## 2026-12-21 — lab-guide 0.1.1: Diagram Fit

- After the 0.1.0 deploy, the live site showed the architecture diagram cut on `/start/architecture/`: the SVG had a 760px minimum width and the page column is about 660px. Local screenshots had only covered the wider home page.
- lab-guide 0.1.1 (A1exsandro/cloud-native-lab-guide#17, commit `b5af0c5`), approved by the owner, produced `lab-guide@sha256:fb6fac72…`, signed and with an SBOM attestation; signature verified and a different identity rejected.
- `kubectl-aws diff -k` showed only the image tag change. The pod runs the signed digest, ready, no restarts.
- Verified on https://lab.nst.art.br in headless Chromium: at 1300px the diagram fits on both pages; at 390px it scrolls as intended. The guide's smoke test now also checks the architecture page.

## 2026-12-23 — Move to OCI Always Free (ARM64)

- The AWS Free Plan ended and AWS closed the account: every endpoint went down and the AWS credentials stopped working. The account is not upgraded; AWS deletes its resources after 2027-03-23. No data was restored: the users were test accounts ([ADR-0016](adr/0016-oci-always-free-arm64-platform.md)).
- OCI A1 capacity was available on a retry: one `VM.Standard.A1.Flex` (2 OCPU, 12 GB, ARM64, Ubuntu 24.04) in São Paulo, on the existing VCN. The account was upgraded to Pay As You Go with a US$ 1 budget alert; only Always Free resources are used. The Cloudflare records point to the new server, "DNS only".
- Server hardening (#86): public NSG attached (SSH and 6443 from the administrator CIDR, 80/443 public), SSH removed from the default security list, Ansible bootstrap with the new `oci_host_firewall` role (Oracle's REJECT rules kept, only the needed ports and the K3s networks allowed, FORWARD reject removed). Checked after a reboot.
- K3s `v1.36.5+k3s1` on arm64 with Traefik, cert-manager and local-path (#87); an HTTP-01 test certificate came from the Let's Encrypt staging server.
- `minio-community:7aac2a2` rebuilt as a multi-arch image from the same pinned commit (#88).
- Platform services from a clean state (#89): every credential generated again into one local file outside the repository; registry, PostgreSQL, Keycloak (realm `Vocabulary`, three clients, one test user) and MinIO (two least-privilege users) deployed and tested. The `ci-push` password was updated in the four application repositories.
- Multi-arch release pipelines (amd64 + arm64): A1exsandro/vocabulary-api#38, A1exsandro/my-vocabulary#16, A1exsandro/portfolio3d#16, A1exsandro/cloud-native-lab-guide#20. Each platform is smoke tested and scanned; the index and each platform image are signed, with one SBOM per platform.
- Applications (#90): vocabulary-api 0.0.10, vocabulary-app 0.0.10 (it also carries the Android privacy page from 0.0.9, A1exsandro/my-vocabulary#12), portfolio3d 0.1.3 and lab-guide 0.1.2. Every running image matches its signed index digest; the API created its tables on startup and returns 401 without a valid token. The owner logged in with the test user and confirmed the app works.
- Node after the move: 8% CPU, 2.3 GiB memory, 7.3 of 45 GB disk.
- Still open: the OpenRouter key for the App AI, and the cleanup in #91 (rename the `aws` overlay and `kubectl-aws`, update CLAUDE.md and the guides, import the network and instance into Terraform).
