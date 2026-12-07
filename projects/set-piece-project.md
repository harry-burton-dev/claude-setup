# set-piece-project

The Setpiece builds repository: the platform's services and their contract packages are built here (ADR 0002), next to the decision records, epic folders, process docs and the scripts that check them. The chassis and service template are built in `Outer-Pale/chassis`; each product application gets its own repository later. `Outer-Pale/setpiece` is unused.

@.planning/PROJECT.md
@.planning/ROADMAP.md
@.planning/STATE.md

# Commands

Run from the repo root with Node 22. There's nothing to install.

- `node scripts/adr-check.mjs`: format check for `docs/chassis/adr/`. This is the only CI check (`.github/workflows/ci.yml`), so it must pass before a PR.
- `node scripts/adr-build.mjs --check`: fails if `docs/chassis/adr-combined.md` is stale. To rebuild it, run `node scripts/adr-build.mjs` and commit the output.
- `node scripts/adr-trace.mjs`: checks the two-way trace between the chassis records and `docs/chassis/chassis-requirements.md`.
- `node scripts/adr-links.mjs`: probes every cited URL. It needs network access and isn't in CI.
- `node scripts/authz-contract-check.mjs`: checks that the copies of the grant command and the `/v1/grants` and `/v1/revokes` bodies in `contracts/permissions/` match what chassis-authz ships (D-16). It runs in the `services` workflow.
- `node --test platform/images/init/test/ scripts/test/`: the script and init-image tests. They need no Docker and no chassis packages, so they run in the cloud session.
- `scripts/authz-check` (host only, on `harry-msi-server`): the Phase 5 host check. `--list` shows the host tests and the skips with reasons; `--dry-run` touches nothing.
- The `authz` and `fga` workflows run against the CI stand-in in `platform/chain/ci/` until Phase 1's base stack lands.

# Sources and authority

- `docs/adr/` holds the 29 master records. They are locked and win over everything else. Don't edit them unless Harry asks.
- `docs/chassis/adr/` holds the chassis records, all Proposed and 14 of them superseded. Edit the records, never `docs/chassis/adr-combined.md`, which is generated.
- After the master records, authority runs: `epics/E01-…/notes/design-checkpoint.md` (rulings R-0 to R-16, punch list P-1 to P-15, §6 build plan), then `checkpoint-scenarios.md`, then the chassis records. The full order is in `docs/process/overnight-project-instructions.md`.
- Linear project descriptions and epic plans are indexes, never sources. Cite a file and section for every requirement or decision.
- ADR 0017 in the chassis set was removed on purpose (`KNOWN_GAPS` in `scripts/adr-lib.mjs`). Don't reuse the number or "fix" the gap.

# Where work happens

- Planning runs through GSD (`.planning/`, milestone v1.0 Walking skeleton): 7 phases derived from the requirements in `.planning/REQUIREMENTS.md`, not from the epic split. Each phase has one parent Linear issue (team OUT, OUT-194 to OUT-200 for Phases 1 to 7), and each GSD plan becomes a sub-issue of it. Chassis work is planned inside the phase that needs it. Design-checkpoint §6 and the epic folders are reference for ordering, risks and checks. The specs and plans in `epics/<CODE>-…/notes/` are reference for a phase. Their issue lists were retired on 30 Nov 2026, and the old Linear issues are canceled: don't follow them.
- Commit and PR titles use `docs(<EPIC>): <what> (<OUT-NNN>)`, for example `docs(E03): file OUT-151 in the epic index (OUT-151)`.
- Claude may squash-merge its own PRs here once CI is green.
- The platform is code, not installed services (Harry, 7 Dec 2026): anything that needs Docker runs in an ephemeral environment, a GitHub Actions runner or this cloud session, from the repository's Compose files and scripts. The cloud session can run Docker: the outerpale-startup hook starts `dockerd` each session, and `docker.io` pulls go through `mirror.gcr.io` because Docker Hub rate-limits the proxy (check with `docker info`). `harry-msi-server` (stacks in `/opt/stacks`) is only for host capacity and real deploys. The cloud session can't read GitHub Packages, so anything that installs the chassis packages runs in CI.
