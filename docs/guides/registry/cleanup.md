# Runbook: Registry Tag Cleanup and Garbage Collection

The private registry (`registry.nst.art.br`, CNCF Distribution 3, namespace `registry`) keeps every pushed image on a 5 GiB local-path volume. Deleting a tag only removes the manifest; the layers stay on disk until garbage collection runs.

Never print the registry credentials. Never delete an image that a pod, a manifest or a planned rollback uses.

---

## 1. Credentials Without Printing Them

Build a temporary `netrc` file (mode 600) from the pull Secret, use it with `curl --netrc-file`, and delete it at the end:

```bash
k() { kubectl --kubeconfig ~/.kube/cloud-native-lab-aws.yaml "$@"; }
umask 077; N=$(mktemp)
k get secret registry-pull-credentials -n vocabulary -o jsonpath='{.data.\.dockerconfigjson}' | base64 -d \
  | python3 -c 'import json,sys,base64
a=json.load(sys.stdin)["auths"]["registry.nst.art.br"]
u,p=base64.b64decode(a["auth"]).decode().split(":",1)
print(f"machine registry.nst.art.br login {u} password {p}")' > "$N"
c() { curl -s --netrc-file "$N" "$@"; }
# ... at the end: rm -f "$N"
```

---

## 2. Decide What to Delete

```bash
c https://registry.nst.art.br/v2/_catalog
c https://registry.nst.art.br/v2/<repository>/tags/list
k get pods -A -o jsonpath='{range .items[*]}{range .spec.containers[*]}{.image}{"\n"}{end}{end}' | grep registry.nst | sort -u
grep -rh "registry.nst.art.br/" platform/kubernetes | sort -u
```

Keep the tags in use, the tags referenced by manifests, and the rollback targets agreed in the journal. Old ReplicaSets with zero replicas may still reference a deleted tag; `kubectl rollout undo` to them would then fail, which is expected.

## 3. Delete Tags by Digest

```bash
A='Accept: application/vnd.oci.image.index.v1+json, application/vnd.docker.distribution.manifest.list.v2+json, application/vnd.oci.image.manifest.v1+json, application/vnd.docker.distribution.manifest.v2+json'
d=$(c -I -H "$A" https://registry.nst.art.br/v2/<repository>/manifests/<tag> | awk 'tolower($1)=="docker-content-digest:" {print $2}' | tr -d '\r')
c -o /dev/null -w '%{http_code}\n' -X DELETE https://registry.nst.art.br/v2/<repository>/manifests/$d   # expect 202
```

Before deleting, compare the digest with the digests of the kept tags: deleting a digest removes every tag that points to it.

## 4. Garbage Collection

Dry-run first, and record how much it would reclaim:

```bash
k exec -n registry deploy/registry -- registry garbage-collect --dry-run /etc/distribution/config.yml
```

Then run it with the registry in read-only mode, so no push can race with the collection. This costs two short restarts, and pulls keep working in read-only mode:

```bash
k set env -n registry deploy/registry REGISTRY_STORAGE_MAINTENANCE_READONLY='{"enabled": true}'
k rollout status -n registry deploy/registry
k exec -n registry deploy/registry -- registry garbage-collect /etc/distribution/config.yml
k set env -n registry deploy/registry REGISTRY_STORAGE_MAINTENANCE_READONLY-
k rollout status -n registry deploy/registry
```

Confirm that the read-only variable is gone (`k get deploy registry -n registry -o yaml | grep READONLY` prints nothing), so the live Deployment matches Git again.

## 5. Verify

- Every kept tag's manifests and blobs return HTTP 200 (`HEAD /v2/<repository>/blobs/<digest>`). Multi-platform tags are indexes: check the child manifests too.
- A real pull works: run a short-lived pod with `imagePullPolicy: Always` and the pull Secret, then delete it.
- Record disk usage before and after (`du -sk /var/lib/registry` in the pod) in the journal.
