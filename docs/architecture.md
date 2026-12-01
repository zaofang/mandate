# Architecture

| Part | Location | State |
|---|---|---|
| Spec | `docs/spec/` | draft, milestone 001 |
| Template | `template/` ([ADR-0014](adr/0014-template-directory.md)), profile additions in `profiles/<profile>/` | done, milestone 002 |
| CLI | `bin/mandate`, `bin/mandate-<cmd>` | `mandate` dispatcher, `mandate-repo` (helper: owner/name), `mandate-tier`, `mandate-tick`, `mandate-next`, `mandate-job` (long jobs outside sessions), `mandate-new`, `mandate-number`, `mandate-block`, `mandate-status`, `mandate-check`, `mandate-gate` (tiers), `mandate-command` (BDFL commands), `mandate-main` (red `main` to a `bug` issue), `mandate-start` and `mandate-token` (runner host); tests in `tests/` |
| Runner host | `runner/` | install script and systemd timer for any Linux host |
| Brand | `docs/brand.md`, `assets/brand/` | done, milestone 001 |

Spec files:

| File | Covers |
|---|---|
| `overview.md` | Roles, authority, gated paths, lifecycle |
| `artifacts.md` | Repository layout and document formats |
| `workflow.md` | Milestone loop, labels, PRs, releases, handoff, reporting |
| `agents.md` | Agent contract; becomes `.mandate/agents.md` in projects |
| `enforcement.md` | Agent identity, CODEOWNERS, rulesets, `mandate-gate`, `mandate-check` |
| `profiles.md` | tooling and game additions |
| `cli.md` | Commands |
