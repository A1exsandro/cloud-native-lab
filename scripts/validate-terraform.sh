#!/usr/bin/env bash
# Validate the Terraform code (cloud-native-lab#44).
#
# Works on a copy of the files Git tracks or would track (never ignored ones),
# so the local state, tfvars and .terraform directory of a workstation are
# never read or modified, and no cloud credentials are needed:
#   1. terraform fmt -check on the whole infrastructure/terraform tree
#   2. terraform init -backend=false + validate on the live AWS stack
#   3. tflint with the AWS ruleset on the live AWS stack
#   4. Trivy misconfiguration scan on the live AWS stack (HIGH and CRITICAL fail)
#
# The OCI stacks (bootstrap/compartment, environments/always-free, modules)
# are archived (ADR-0012): only formatting is checked there.
#
# Tools run as containers pinned by digest, the same ones CI uses.
# Usage: scripts/validate-terraform.sh
set -euo pipefail

TERRAFORM_IMAGE="hashicorp/terraform:1.15.8@sha256:7ae513256f7ce67879e218ae8593d6fbe216ec9e123abe6c94e4e10704857963"
TFLINT_IMAGE="ghcr.io/terraform-linters/tflint:v0.66.0@sha256:65b9944a9274c4989492c1d79998c2801664bf8a55fddb4bd3a9e6d73a006ddc"
TRIVY_IMAGE="aquasec/trivy:0.77.0@sha256:6c905f47039ccead7e05e9c452b9a880e02d5a410d7eb6b70fa71fd9f7f54a36"
STACK="infrastructure/terraform/environments/aws"

repo_root="$(git -C "$(dirname "$0")" rev-parse --show-toplevel)"
cd "$repo_root"

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
git ls-files -z --cached --others --exclude-standard infrastructure/terraform .tflint.hcl .trivyignore.yaml \
  | tar --null -T - -cf - | tar -C "$work" -xf -

as_user=(--user "$(id -u):$(id -g)" -e HOME=/tmp)
# tflint keeps its plugin in the work copy between the init and lint runs.
tflint_env=(-e TFLINT_PLUGIN_DIR=/w/.tflint.d)
# In CI, GITHUB_TOKEN avoids GitHub API rate limits while downloading the plugin.
[[ -n "${GITHUB_TOKEN:-}" ]] && tflint_env+=(-e GITHUB_TOKEN)

echo "--- terraform fmt"
docker run --rm --network none "${as_user[@]}" -v "$work:/w" -w /w "$TERRAFORM_IMAGE" \
  fmt -check -recursive -diff infrastructure/terraform

echo "--- terraform validate ($STACK)"
docker run --rm "${as_user[@]}" -v "$work:/w" -w "/w/$STACK" "$TERRAFORM_IMAGE" \
  init -backend=false -input=false -no-color > /dev/null
docker run --rm --network none "${as_user[@]}" -v "$work:/w" -w "/w/$STACK" "$TERRAFORM_IMAGE" \
  validate -no-color

echo "--- tflint ($STACK)"
docker run --rm "${as_user[@]}" "${tflint_env[@]}" -v "$work:/w" -w "/w/$STACK" "$TFLINT_IMAGE" \
  --config /w/.tflint.hcl --init > /dev/null
docker run --rm --network none "${as_user[@]}" "${tflint_env[@]}" -v "$work:/w" -w "/w/$STACK" "$TFLINT_IMAGE" \
  --config /w/.tflint.hcl --format compact

echo "--- trivy config ($STACK)"
trivy_args=(config --quiet --exit-code 1 --severity "HIGH,CRITICAL" --tf-exclude-downloaded-modules)
[[ -f "$work/.trivyignore.yaml" ]] && trivy_args+=(--ignorefile /w/.trivyignore.yaml)
docker run --rm "${as_user[@]}" -v "$work:/w:ro" -e TRIVY_CACHE_DIR=/tmp/trivy "$TRIVY_IMAGE" \
  "${trivy_args[@]}" "/w/$STACK"

echo "terraform validation passed"
