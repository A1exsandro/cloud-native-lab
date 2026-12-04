#!/usr/bin/env bash
# Validate every Kubernetes entry point in platform/kubernetes (cloud-native-lab#43).
#
# 1. Copies only files Git tracks or would track (never ignored ones), so real
#    Secret source files on this machine are never read.
# 2. Creates placeholder files for the git-ignored files that secretGenerator
#    entries expect (value: "placeholder").
# 3. Renders each overlay with kustomize, validates the output with
#    kubeconform (strict, with CRD schemas) and lints it with kube-linter.
#
# Tools run as containers pinned by digest, the same ones CI uses. Only
# kubeconform needs the network (to download JSON schemas).
#
# Usage: scripts/validate-kubernetes.sh
# Environment: KEEP_RENDERED=1 keeps the rendered manifests and prints the path.
set -euo pipefail

KUSTOMIZE_IMAGE="registry.k8s.io/kustomize/kustomize:v5.8.3@sha256:429eda4a1c76a7de458d0c4ca3ded9b5d764899ff6bdaeccc1d98b1b6ee873e4"
KUBECONFORM_IMAGE="ghcr.io/yannh/kubeconform:v0.8.0@sha256:faffaf43f95aa6425306e1ab8d6fcad72acb9049158f38e574c085ea1ec0f64e"
KUBE_LINTER_IMAGE="stackrox/kube-linter:v0.8.3@sha256:f2bfce7879206d32f69ab6572c376f916643f54ca291ac38cf7d01ef591ff3f9"
# Newest schemas published for kubeconform; the cluster runs 1.36.
KUBERNETES_SCHEMA_VERSION="1.34.0"

repo_root="$(git -C "$(dirname "$0")" rev-parse --show-toplevel)"
cd "$repo_root"

work="$(mktemp -d)"
if [[ "${KEEP_RENDERED:-0}" == "1" ]]; then
  trap 'echo "rendered manifests kept in $work/rendered"' EXIT
else
  trap 'rm -rf "$work"' EXIT
fi
mkdir -p "$work/rendered"

# 1. Tracked files only.
git ls-files -z --cached --others --exclude-standard platform/kubernetes | tar --null -T - -cf - | tar -C "$work" -xf -

# 2. Placeholders for files that secretGenerator entries reference.
python3 - "$work/platform/kubernetes" <<'EOF'
import pathlib, sys, yaml
root = pathlib.Path(sys.argv[1])
for kfile in sorted(root.rglob("kustomization.yaml")):
    k = yaml.safe_load(kfile.read_text()) or {}
    for gen in k.get("secretGenerator") or []:
        for entry in gen.get("files") or []:
            path = kfile.parent / entry.split("=", 1)[-1]
            if not path.exists():
                path.parent.mkdir(parents=True, exist_ok=True)
                path.write_text("placeholder\n")
                print(f"placeholder: {path.relative_to(root)}")
EOF

# Entry points that are applied to a cluster.
mapfile -t targets < <(cd "$work/platform/kubernetes" \
  && find overlays platform -name kustomization.yaml -printf '%h\n' | sort)

# 3a. Render.
for target in "${targets[@]}"; do
  out="$work/rendered/${target//\//_}.yaml"
  docker run --rm --network none --user "$(id -u):$(id -g)" \
    -v "$work/platform/kubernetes:/k:ro" "$KUSTOMIZE_IMAGE" build "/k/$target" > "$out"
  echo "rendered: $target ($(grep -c '^kind:' "$out") objects)"
done

# 3b. Schema validation. CustomResourceDefinitions are skipped: kubeconform
# publishes no schema for them, and the only ones here are the vendored
# upstream cert-manager CRDs. Custom resources themselves (ClusterIssuer,
# HelmChartConfig) are validated against the CRDs-catalog schemas.
echo "--- kubeconform (Kubernetes $KUBERNETES_SCHEMA_VERSION schemas, strict)"
docker run --rm -v "$work/rendered:/r:ro" "$KUBECONFORM_IMAGE" \
  -strict -summary -output text \
  -kubernetes-version "$KUBERNETES_SCHEMA_VERSION" \
  -skip CustomResourceDefinition \
  -schema-location default \
  -schema-location 'https://raw.githubusercontent.com/datreeio/CRDs-catalog/main/{{.Group}}/{{.ResourceKind}}_{{.ResourceAPIVersion}}.json' \
  /r

# 3c. Best-practice lint.
echo "--- kube-linter"
# The vendored upstream cert-manager manifest is not linted: it is replaced
# as a whole on upgrade, never edited here. Exceptions in our own manifests
# are annotations (ignore-check.kube-linter.io/<check>) with a reason.
rm "$work/rendered/platform_cert-manager.yaml"
docker run --rm --network none -v "$work/rendered:/r:ro" -v "$repo_root/.kube-linter.yaml:/config.yaml:ro" \
  "$KUBE_LINTER_IMAGE" lint --config /config.yaml /r

echo "kubernetes validation passed"
