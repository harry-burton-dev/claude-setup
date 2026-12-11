# Cloud environment settings

Checked against code.claude.com on 26 Nov 2026 (cloud-environments, claude-code-on-the-web, routines and plugins/install).

## Settings

| Setting | Use | Why |
|---|---|---|
| **Setup script** | `cloud/bootstrap.sh`, pasted in once | It runs as root on Ubuntu 24.04, clones this repository and runs `cloud/setup.sh` from it. The result is cached for about 7 days, and the script runs again when the pasted script or the allowed domains change. So a pushed change reaches an environment within 7 days; to get it sooner, make any edit to the pasted script, such as a comment |
| **Network access** | **Unrestricted** (the Outer-Pale environment, chosen 27 Nov 2026) | Node 26 comes from `nodejs.org`, and the Langfuse Funnel host must be reachable. Under **Limited**, allow `nodejs.org` and add a project's own registries (for example `quay.io` for Debezium images) in **that project's** environment |
| **Environment variables** | Langfuse plugin only: `LANGFUSE_BASE_URL`, `LANGFUSE_PUBLIC_KEY` and `LANGFUSE_SECRET_KEY` as placeholders (`pk-lf-proxy-injected`, `sk-lf-proxy-injected`), `CC_LANGFUSE_CAPTURE_IMAGES=false` | The real keys are a **network secret** (Basic: public key as username, secret key as password) on `harry-msi-server.tailfb071b.ts.net`; the proxy overwrites the placeholder auth header. The old `OTEL_*` trace variables were removed on 27 Nov 2026. `CLAUDE_CODE_ENABLE_TELEMETRY` and `CLAUDE_CODE_ENHANCED_TELEMETRY_BETA` are left over and do nothing without an exporter; a session can't unset them, so remove them in Settings |
| **Number of environments** | One generic environment, plus one per project whose domains or secrets differ | Each environment has its own allowlist and variables |

## GitHub Packages (npm.pkg.github.com and ghcr.io)

The chassis packages (`@outer-pale/chassis-*`) and images such as `ghcr.io/outer-pale/setpiece-init` are private. A cloud session's GitHub proxy covers only the attached repositories' git and API, not the registries, so `pnpm install` gets 401 without a token of its own. Checked on 11 Dec 2026: anonymous and the proxy's `GH_TOKEN` both get 401, and a token the session sends reaches `npm.pkg.github.com` unchanged.

- **Token:** a classic personal access token with only `read:packages` (the npm registry takes classic tokens only). Name it `claude-cloud-packages-read`. Give it an expiry and note the date.
- **Where:** the environment's **Environment variables**, as `GITHUB_PACKAGES_TOKEN=<token>`. Not a network secret: Setpiece's scripts pass the token into Docker builds as a file, so it must exist in the VM. Any command in the session can read it, which `read:packages` keeps harmless.
- **What uses it:** the `outerpale-startup` SessionStart hook `packages-login.sh`, at every session start (the setup script can't read the environment's variables). It writes the user npmrc, `~/.docker/config.json` for `ghcr.io`, and `~/.config/setpiece/packages-token`. Without the variable it says so when a checkout's `.npmrc` points at GitHub Packages.
- **Check:** in a new session, `pnpm view @outer-pale/chassis-core version` run in `set-piece-project` prints a version. A VM built before this hook existed gets it one session later (the first session updates claude-setup, the next loads the hook).

## What a cloud VM gets, and from where

| Thing | Comes from | Notes |
|---|---|---|
| User `CLAUDE.md` | `cloud/setup.sh`, through `install.sh` | Documented to load. Check it with `/context`, under Memory files |
| Skills, agents, commands in `~/.claude` | `install.sh` | **Not confirmed by the docs.** The docs only promise skills from the repository's `.claude/` and from claude.ai. Check them in the first session |
| Plugins in `plugins.lock` and the pasted script's `ENV_PLUGINS` | `install.sh`, through `claude plugin install` | Documented as a setup-script use, but the docs do not confirm they load. Check them in the first session |
| Project `CLAUDE.md` (`./CLAUDE.md` in the checkout) | The `outerpale-startup` plugin's SessionStart hook, from `projects/<repo>.md` | Copied on the first session and kept out of git. That session gets the text from the hook, since the file only loads from the next session |
| Plugins and connectors on claude.ai | Your account | Connectors load. Of the account plugins, only `cowork-plugin-management` reached a session on 27 Nov 2026 (`claude plugin list`, "Synced from claude.ai") |
| Project `CLAUDE.md`, `.claude/settings.json`, `.claude/skills/` | The repository | Loaded in a single-repository session, not in project threads |
| User `settings.json` hooks | Nothing | **User-level hooks do not run in the cloud.** Plugin hooks do: every `plugins.lock` plugin's hooks fired in a session on 27 Nov 2026 |
| Memory | `outerpale-mem` and `outerpale-mem-global`, from OneDrive | Claude Code's own auto memory is off in cloud sessions. Repository memory loads only when the session starts in the repository: a session with several repositories, which starts in their parent folder, gets none yet |
| Docker and `docker compose` | Already on the VM | Containers and background services must be started again in every session |
| Node 26, pnpm, jq, shellcheck, ripgrep | `cloud/setup.sh` | Node 22 is already installed. The script installs 26 over it in `/opt/node22`, which comes first on PATH, and puts corepack back, because Node 25 and later no longer bundle it |

## Limits that shape how projects run in the cloud

- **Commands time out** after 2 minutes by default, and 10 minutes at most. Run long work, such as bringing up a full Compose stack, in the background.
- **Idle VMs pause** and can be reclaimed. Nothing running survives, only files do.
- **GitHub access** goes through a proxy, and only for the repositories attached to the session. Cloning this public repository from a setup script works (checked on 27 Nov 2026). If it ever fails, attach `claude-setup` to the environment as a second repository and point `bootstrap.sh` at that checkout's `cloud/setup.sh`.
- **Running when your PC is off:** sessions and routines (`/schedule`: hourly at most, plus API triggers and GitHub pull request, release and issue events) run on Anthropic's machines. Auto-fix watches pull requests for CI failures and review comments.

## First-session checklist

Run these once, in a new session, after you change the environment:

1. `cat ~/.claude/claude-setup.status`. It should say `warnings: none`.
2. `/context`. `/root/.claude/CLAUDE.md` should be listed under Memory files.
3. `node --version` should print v26, and `pnpm --version` should print a version.
4. Once skills or plugins are listed: check that they show in the skill and plugin lists. If they don't, move them into each repository's `.claude/`, which is documented to load.

## Claude.ai account plugins

Account plugins cost context in every session they reach. On 27 Nov 2026 Harry removed the ones listed here earlier; only `cowork-plugin-management` was still syncing. `outerpale-devops` stays off the account, because `plugins.lock` installs it and it would otherwise load twice. Plugins are never committed to project repositories.

## GitHub tools

Cloud sessions have two GitHub servers, on purpose. Lowercase `github` carries the Actions tools (`actions_*`, `get_job_logs`), and capitalised `GitHub` (Harry's custom connector) carries the `search_*` tools. Most other tools appear on both, which costs context; that is accepted.
