# Contributing

Cloud Native Lab is a personal project that runs applications people use. Suggestions, questions and bug reports are welcome as issues. Pull requests are welcome too, but open an issue first so the change can be discussed.

## Workflow

1. **Issue first.** Every change starts as an issue on the [project board](https://github.com/users/A1exsandro/projects/3), with context and a task list.
2. **Branch from `develop`** as `feature/<issue>-<short-description>`, for example `feature/57-contributing-guide`.
3. **Commit** using [Conventional Commits](https://www.conventionalcommits.org/), for example `feat(kubernetes): add portfolio3d overlay` or `docs(adr): ADR-0014 image supply chain`.
4. **Open a pull request** to `develop` that references the issue (`Closes #57`). CI must pass.
5. **Release:** `develop` is merged to `main` through a pull request. There are no direct commits to `main`.

Full details: [docs/conventions.md](docs/conventions.md).

## Documentation

- **Decisions** with lasting impact are recorded as an ADR in [docs/adr/](docs/adr/), using [the template](docs/adr/template.md), and listed in [docs/decisions.md](docs/decisions.md).
- **Operations** performed on the environment (what was done, how it was verified) are recorded in [docs/journal.md](docs/journal.md), in a separate commit.
- Documentation is written in English.

## Security

- Never commit secrets: passwords, tokens, keys, `.env` files, kubeconfigs or Kubernetes Secret values.
- Credentials are kept in Kubernetes Secrets and protected local files, and are referenced, never printed, in documentation.
- To report a security issue, do not describe it in a public issue: open an issue asking for a private contact, without details.
