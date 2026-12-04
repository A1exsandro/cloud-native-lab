# GitHub Actions

Workflows live in [`.github/workflows`](../../.github/workflows), where GitHub runs them. This page lists them and the rules they follow.

| Workflow | Checks | Issue |
|---|---|---|
| [`security.yml`](../../.github/workflows/security.yml) | gitleaks over the full Git history (redacted output); shellcheck on every tracked `*.sh` | #42 |
| [`kubernetes.yml`](../../.github/workflows/kubernetes.yml) | Renders every overlay with placeholder Secret files ([`scripts/validate-kubernetes.sh`](../../scripts/validate-kubernetes.sh)), validates with kubeconform (strict, CRD schemas) and lints with kube-linter | #43 |

Planned in [v0.2 — CI](../../docs/roadmap.md): Terraform checks (#44), branch protection (#46) and Renovate (#47).

## Rules

- Actions are pinned by commit SHA, and tool images by digest, with the version in a comment or tag.
- `permissions: contents: read` by default; extra permissions only in the job that needs them.
- `persist-credentials: false` on checkout.
- No production credentials in this repository's workflows. Secret files needed to render manifests are replaced by placeholders in CI.
- Tools run in containers with `--network none` whenever they do not need the network.

## Running the checks locally

```bash
docker run --rm --network none -v "$PWD:/repo:ro" zricethezav/gitleaks:v8.30.1 git /repo --redact --no-banner
docker run --rm --network none -v "$PWD:/mnt:ro" -w /mnt koalaman/shellcheck:v0.12.0 $(git ls-files '*.sh')
```

```bash
./scripts/validate-kubernetes.sh        # same check as kubernetes.yml; run it before kubectl-aws apply
```

Exceptions are written next to the code, with a reason:

- shellcheck: `# shellcheck disable=SCxxxx # reason`
- kube-linter: annotation `ignore-check.kube-linter.io/<check>: "<reason>"` on the object. Only default checks run ([`.kube-linter.yaml`](../../.kube-linter.yaml)), and new workloads are always checked.
