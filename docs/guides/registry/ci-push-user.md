# Runbook: Registry CI Push User (`ci-push`)

[ADR-0014](../../adr/0014-image-supply-chain.md) gives CI its own registry user, `ci-push`, so CI access can be revoked without touching the cluster's pull Secrets (`registry-admin`).

Never print a password or the htpasswd file. Passwords travel through files with mode `600` and standard input only.

| Item | Where |
|---|---|
| Password (local copy) | `~/.config/cloud-native-lab/registry-ci-push`, mode `600` |
| htpasswd source file | `platform/kubernetes/overlays/aws/registry/secrets/htpasswd` (git-ignored, mode `600`) in the clone that holds the registry Secret sources |
| In the cluster | `Secret/registry-auth`, key `htpasswd`, namespace `registry` |
| In GitHub | Environment `release` of vocabulary-api, my-vocabulary and portfolio3d: secrets `REGISTRY_USERNAME`, `REGISTRY_PASSWORD` |

---

## 1. Create or Rotate the User

```bash
k() { kubectl --kubeconfig ~/.kube/cloud-native-lab-aws.yaml "$@"; }
SRC=<clone>/platform/kubernetes/overlays/aws/registry/secrets/htpasswd
PW=~/.config/cloud-native-lab/registry-ci-push
umask 077

# 1. The source file must match the cluster before changing it.
[ "$(sha256sum < "$SRC")" = "$(k get secret registry-auth -n registry -o jsonpath='{.data.htpasswd}' | base64 -d | sha256sum)" ] && echo match

# 2. New password (rotation: overwrite the file).
python3 -c 'import secrets; print(secrets.token_urlsafe(32))' > "$PW"

# 3. Replace the ci-push line with a bcrypt hash; the password goes through stdin.
cp "$SRC" "$SRC.bak"
{ grep -v '^ci-push:' "$SRC.bak"; docker run --rm -i --network none httpd:2.4-alpine htpasswd -niB ci-push < "$PW" | sed '/^$/d'; } > "$SRC"

# 4. Update the Secret from the file, then restart the registry so it reloads the file.
k create secret generic registry-auth -n registry --from-file=htpasswd="$SRC" --dry-run=client -o yaml | k apply -f -
k rollout restart -n registry deploy/registry && k rollout status -n registry deploy/registry
```

Keep `$SRC.bak` until step 2 below passes, then delete it.

## 2. Verify

```bash
# ci-push authenticates (HTTP 200).
curl -s -o /dev/null -w '%{http_code}\n' -K - https://registry.nst.art.br/v2/ <<< "user = \"ci-push:$(cat "$PW")\""
```

Then confirm that `registry-admin` still works: a pod pulls an image with `imagePullPolicy: Always` (see [cleanup runbook](cleanup.md), section 5).

## 3. Store the Password in GitHub

For each application repository (`vocabulary-api`, `my-vocabulary`, `portfolio3d`):

```bash
R=A1exsandro/<repository>
gh secret set REGISTRY_USERNAME --env release -R "$R" --body ci-push
gh secret set REGISTRY_PASSWORD --env release -R "$R" < "$PW"
```

The `release` environment requires the owner's approval and accepts only `v*` tags.

## 4. Revoke

Remove the `ci-push:` line from the source file, repeat step 1.4, and delete the GitHub secrets (`gh secret delete REGISTRY_PASSWORD --env release -R "$R"`). The cluster keeps pulling with `registry-admin`.

Rotate the password at least once a year, and immediately if a workflow log or a repository could have exposed it.
