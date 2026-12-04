# ADR-0014 — Image Supply Chain: CI Push User, Trivy, SBOM and Cosign Keyless

**Status:** Accepted

**Date:** 2026-12-03

---

## 1. Context

Application images (`vocabulary-api`, `vocabulary-app`, `portfolio3d`) are built on a workstation and pushed by hand to the private registry `registry.nst.art.br` (CNCF Distribution 3, htpasswd authentication). Nothing records which commit an image came from beyond a label, images are not scanned, and nothing proves who built them.

v0.2 moves the build to GitHub Actions in each application repository. That raises three questions: how CI authenticates to the private registry, how images are signed, and what evidence travels with each image.

Constraints:

- **Zero cost.** The application repositories are public, so GitHub-hosted runners, environments with required reviewers and Sigstore's public infrastructure are free. No paid service or plan.
- **Single operator.** Deploys stay manual through this repository until GitOps arrives in v0.3.
- The registry uses **htpasswd**, which has no per-user authorization: any authenticated user can pull, push and delete in every repository. Today a single user, `registry-admin`, serves the workstation and the cluster's pull Secrets.

---

## 2. Decision

| Item | Decision |
|---|---|
| Trigger | Pull requests: lint, tests and a Docker build without push. Release tags `vX.Y.Z`: build, scan, push and sign |
| Registry identity | A dedicated htpasswd user **`ci-push`**, used only by CI |
| Where its password lives | A GitHub Actions secret in a protected environment **`release`** of each application repository; locally in a mode `600` file outside any repository |
| Gate | The `release` environment requires the owner's approval and only accepts `v*` tags |
| Scan | Trivy image scan; fixable CRITICAL vulnerabilities fail the release |
| SBOM | Generated in CI (SPDX) and attached to the image as a cosign attestation |
| Signature | **cosign keyless** with GitHub OIDC (Sigstore Fulcio and Rekor), by digest |
| Verification | `cosign verify` with the workflow identity, by hand now; enforced in the cluster with Kyverno in v0.4 |

The image naming convention stays `registry.nst.art.br/<application>:<version>`, and the version tag matches the Git tag.

---

## 3. Alternatives Considered

### 3.1 Reuse `registry-admin` in CI

One credential fewer, but the same password would sit in the cluster, on the workstation and in three GitHub repositories. Revoking CI access would mean rotating the cluster's pull Secrets too. Rejected.

### 3.2 Publish to GHCR and copy to the private registry by hand

No registry credential leaves the cluster, and GHCR is free for public images. But every release needs a manual copy step, and the private registry stops being where CI publishes. Kept as the fallback if `ci-push` is ever compromised.

### 3.3 Token authentication with per-repository scopes

Distribution supports a token server that can restrict a user to push on one repository. It needs another service to run and secure, which is out of proportion for three images and one operator.

### 3.4 Cosign with a long-lived key pair

Works offline, but adds a private key to store, protect and rotate in three repositories. Keyless signing ties the signature to the workflow and commit instead, with no key to leak. The signatures go to the public Rekor log, which is acceptable because the repositories are already public.

---

## 4. Consequences

### Positive

- Every released image is traceable to a tag, a commit and a workflow run, and carries a scan result and an SBOM.
- CI access can be revoked by removing one htpasswd line, without touching the cluster's pull Secrets.
- No signing key to manage.

### Negative

- **htpasswd has no per-user authorization:** a leaked `ci-push` password allows pushing and deleting any image. Mitigations: approval gate, tag-only trigger, secret scoped to an environment, rotation runbook, and Kyverno signature verification in v0.4, which would reject an unsigned image even if one were pushed.
- Releases wait for the owner's approval, on purpose.
- The registry must be reachable from GitHub-hosted runners; it already is, over HTTPS with authentication.

---

## 5. References

- cloud-native-lab#45 (this decision), vocabulary-api#23, my-vocabulary#2, portfolio3d#7.
- Runbook: [Registry CI push user](../guides/registry/ci-push-user.md).
- Sigstore keyless signing: <https://docs.sigstore.dev/cosign/signing/overview/>
- GitHub environments: <https://docs.github.com/actions/deployment/targeting-different-environments/using-environments-for-deployment>
