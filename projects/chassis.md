# chassis

The Setpiece service chassis: eight packages, the copier service template (`template/`), the distroless base image (`images/base/`) and the reusable release workflow that every Setpiece service builds on. Its only consumer is `Outer-Pale/set-piece-project`, which pins the packages by exact version and `release.yml` by tag.

# Commands

Node 26 (`.node-version`) and pnpm 12, from the repo root.

- `pnpm install --frozen-lockfile`, then `pnpm build`.
- `pnpm test`: type-checks each package (`tsconfig.json`, plus `tsconfig.test.json` where it exists) and runs vitest. Tests that start Postgres, Kafka or OpenFGA use testcontainers and need Docker, which the cloud session has: the outerpale-startup hook starts `dockerd` each session, and `docker.io` pulls go through `mirror.gcr.io` (check with `docker info`). Run one file at a time while working, for example `npx vitest run test/db-tx.test.ts` in `packages/chassis-db`.
- `pnpm check`: publint, attw and API Extractor. A change to a package's public API fails it until `packages/<pkg>/etc/<pkg>.api.md` is updated: copy it from `packages/<pkg>/temp/` after `pnpm build`, and commit it.
- The full CI gate is `.github/workflows/ci.yml`; `template-check.yml` generates a service from the template and runs its checks.

# Releasing

- The eight `@outer-pale/chassis-*` packages are one fixed changeset group: they always share a version.
- A release is a PR that adds a `.changeset/*.md` and runs `pnpm changeset version` (which bumps every package and writes the changelogs). Every push to `main` publishes to GitHub Packages (`publish.yml`), so merging that PR is the release.
- A cloud session can't read GitHub Packages (`npm view` gives 401), so confirm a release from the `publish` run's log on the merge commit (`gh api repos/Outer-Pale/chassis/actions/runs/<id>/logs`): its `verify-published` job prints `published-check @outer-pale/<pkg>@<version> ok` for each of the eight packages.
- `release.yml` is consumed as `Outer-Pale/chassis/.github/workflows/release.yml@vX.Y.Z`. Tags are created by Harry, not by Claude: this session can't push tags. A change that only touches a package doesn't need a new tag.
- After a release, Setpiece moves its catalog in `pnpm-workspace.yaml`, the version checks in `.github/workflows/services.yml`, and each `contracts/*/declarations.json` `chassisVersion`. Each Setpiece phase branch keeps its own pin.

# Sources and authority

- The design is in Setpiece, not here: the master ADRs (`docs/adr/`, locked), then `epics/E01-design-the-service-chassis/notes/design-checkpoint.md`, then the chassis ADRs in `docs/chassis/adr/`. Cite a file and section for a behaviour change.

# Where work happens

- Work is planned in Setpiece's GSD phases (`.planning/` there); each chassis PR names the phase's Linear issue, for example `(OUT-198)`.
- Commit and PR titles: `<type>(<scope>): <what> (<OUT-NNN>)`, where scope is the package or the phase (`fix(events): …`, `feat(05): …`).
- Claude may squash-merge its own PRs here once CI is green.

# Gotchas

- `@platformatic/kafka` delivers a header with no value as `undefined`, and Debezium writes null outbox columns as such headers. Never call `.toString()` on a header value without a null check.
- A command or audit record carries no `aggregateversion`; only events do (chassis ADR 0012, required per kind).
- The consumer (`startEvents`) logs nothing unless it is given a `logger`; its `LoopLogger` is `(message, fields)`, while pino is `(fields, message)`.
