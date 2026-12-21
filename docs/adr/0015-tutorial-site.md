# ADR-0015 — Tutorial Site: Static Astro + Starlight at lab.nst.art.br

**Status:** Accepted

**Date:** 2026-12-21

---

## 1. Context

The platform is documented for its operator: ADRs record why, runbooks record how, and the journal records what happened. None of this is written for someone who wants to build the same platform from zero, and none of it shows the architecture visually.

The goal is a public tutorial that:

- teaches how to build the platform **and why** each choice was made, with exact commands;
- shows the real architecture as an interactive 3D view, which also works without WebGL;
- runs on this cluster as one more application, following the same supply chain as the others ([ADR-0014](0014-image-supply-chain.md)).

Constraints:

- **Zero cost** (no paid hosting, service or plan).
- **One maintainer** and a small cluster: the site must need almost no CPU, memory or operations.
- **Accuracy:** a tutorial whose commands do not match the real repository is worse than no tutorial.
- **Search engines** must be able to read the content; tutorials are found through search.

---

## 2. Decision

| Item | Decision |
|---|---|
| Framework | **Astro** with the **Starlight** documentation theme: static HTML from Markdown and MDX, with navigation, search (Pagefind) and code blocks included |
| 3D | **React + React Three Fiber** as Astro islands, loaded only on pages that show a scene, with a 2D fallback |
| Backend | **None.** No API, database or secret. The architecture data is a JSON file in the repository |
| Repository | A separate public repository, **`A1exsandro/cloud-native-lab-guide`**, with its own CI and signed releases; manifests stay here ([ADR-0010](0010-application-repository-strategy.md)) |
| Hosting | Namespace **`lab-guide`**, non-root nginx image `registry.nst.art.br/lab-guide:<version>`, served at **`lab.nst.art.br`** with a Let's Encrypt certificate |
| Source of truth | This repository stays the reference. The guide links to files at a **release tag**, so its commands match a known version |
| Language and licenses | English. Code under MIT; tutorial text and images under CC BY 4.0 |

Decisions about the site's internals (component structure, 3D fallback rules, writing style) are recorded as ADRs in the guide repository.

---

## 3. Alternatives Considered

### 3.1 Vite + React single-page application

The stack the maintainer already uses in portfolio3d. But the content would be rendered by JavaScript, which search engines and slow devices handle badly, and navigation, search and the page structure would have to be built by hand. Rejected for a content-heavy site.

### 3.2 Next.js

Renders HTML on the server and is a well-known skill. Its main strengths (server rendering, API routes, image optimization) need a Node.js server, which adds a running process to secure and update. A static export removes the server, but then Next.js offers nothing for documentation that Starlight does not already include. Rejected: more moving parts for the same result.

### 3.3 Tutorial inside this repository

No new repository or deployment. But it would mix the operator's reference with teaching material, have no 3D and no search, and every typo fix would run the platform's infrastructure checks. Rejected.

### 3.4 An API for live cluster data

Showing real pod status in the 3D view would be impressive, but it needs credentials to the cluster, a public endpoint and a backend to maintain, before the platform has observability (v0.5). Deferred: it can become its own chapter later, with its own ADR.

---

## 4. Consequences

### Positive

- Static files only: almost no attack surface, about 10m CPU and 32Mi memory, and a rollback is just the previous image tag.
- The 3D JavaScript is loaded only where it is used, so text pages stay fast.
- The guide becomes a fifth repository with the same CI, signing and branch rules, which shows the platform's own conventions in use.

### Negative

- A new framework to learn (Astro), although the 3D code stays React.
- The guide can drift from the platform. Mitigation: commands pinned to release tags, a link checker in CI, and a chapter update as part of each lab release.
- The architecture JSON must be updated by hand when the platform changes.
- One more namespace, image and certificate to operate.

---

## 5. References

- cloud-native-lab#78 (this decision), cloud-native-lab#79 (deployment).
- A1exsandro/cloud-native-lab-guide#1–#6 (milestone v0.1 - MVP).
- Astro: <https://docs.astro.build> · Starlight: <https://starlight.astro.build> · React Three Fiber: <https://r3f.docs.pmnd.rs>
- CC BY 4.0: <https://creativecommons.org/licenses/by/4.0/>
