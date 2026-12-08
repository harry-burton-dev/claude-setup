# plugins

Harry's own Claude Code plugins and their marketplace, named `plugins`. This repository is the master copy of each plugin. It is private.

# Commands

- `claude plugin validate .` checks the marketplace, and `claude plugin validate plugins/<name>` checks one plugin. Both must pass before a PR.
- `claude plugin test plugins/magister-avatar` and `claude plugin test plugins/send-to-todoist` run the two mods' tests. Run the one your change touches.

# Where work happens

- One branch and one PR per change. Claude reviews its own PR, and may squash-merge it once the commands above pass.
- No GitHub Actions here: don't add workflows. The checks are light enough to run in the session, so run them there and say what they printed in the PR.

# Conventions

- A new plugin goes in `plugins/<name>/` and gets an entry in `.claude-plugin/marketplace.json` with `"source": "./plugins/<name>"`.
- A PR that changes a plugin bumps `version` in that plugin's `.claude-plugin/plugin.json`.

# Gotchas

- Machines and cloud VMs still install these plugins from claude-setup's older copies (`plugins.lock` there). A change here reaches no session until claude-setup is switched to install from this repository. Don't copy changes back to claude-setup unless asked.
- The plugins' other tests and docs are still in claude-setup: `tests/test.sh`, `tests/hook-contract.sh`, `tests/evals/`, `docs/magister.md`, `docs/memory.md`, `docs/design/jit-testing.md`.
