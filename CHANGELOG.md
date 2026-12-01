# Changelog

## Unreleased

### Changed
- `agent-pr` assigns every PR it opens to the BDFL and requests his review, so agent PRs show on his GitHub pull request pages and notify him.
- Agents never open a PR through the BDFL's account, even in a session that runs as him: `agent-pr` opens it as the App, so he can approve it. `mandate status` prints `bdfl-pr #N` for an open BDFL-authored PR whose commits carry a `Session:` line.
- Required checks run on `merge_group`, so a project can turn on the merge queue: `mandate-check` fails when one does not. The template's `mandate-check` runs in the queue against the queue's base commit; `mandate-gate` skips itself there (skipped reports success), as must any check that judges the PR rather than the code, such as a sign-off check.
- G4 gates only what decides who can merge what: `.mandate/policy.yml`, `.mandate/version`, CODEOWNERS, rulesets, workflows and, in Mandate, the gate code. Files listed under the new policy key `instructions` (`CLAUDE.md`, `.mandate/` prompts and contract; in Mandate also `template/` prompts and `docs/spec/`) are Review: an independent reviewer session approves them, and its approve never passes Gate.
- A commit's sessions are its `Session:` lines anywhere in the message, not only git trailers: a squash on `main` puts GitHub's `Co-authored-by:` in its own paragraph. `mandate-gate` reads them that way.
- `mandate-gate` keeps a PR Auto when it only adds lines to a file under `oracles`; removing or changing a line, or deleting or moving the file, stays Review.
- `mandate-check` fails when a ruleset allows merge methods other than the policy's `merge_method`. Squash commits carry the PR's commit messages, so `Session:` lines reach `main`; Mandate does not use DCO.
- Review tier no longer falls to the BDFL: `mandate-gate` labels Review-tier PRs `review` instead of requesting his review, `mandate next --review [--claim]` returns the oldest one without a verdict on its head or a live reviewer, and `mandate tick` starts a reviewer session for it (`review <repo> <pr> <session>`) before work sessions, from the same budget.
- `ci` runs on `main` after every merge and nightly; the new `mandate-main` workflow keeps one `bug` issue open while `main` is red and closes it when green. `mandate-check` requires the `ci` job to sit in a workflow named `ci` that runs on `push` and `schedule`.
- `mandate status` prints `ci-down`, `stalled` and runner `identity` lines first; open asks are found again after GitHub search began requiring `is:issue` or `is:pr`.
- `mandate-check` fails when a required check could be reported by more than one job, so a look-alike job cannot stand in for `mandate-gate` or `mandate-check`.
- Every workflow is G4: CODEOWNERS owns `.github/workflows/`, so project CI changes are gated.
- `agent-pr` runs on `workflow_run` from the default branch and reads the App key from the `agent-pr` environment; a new secret-free `agent-push` workflow triggers it.
- `mandate next` treats a `wip` claim with no activity for two hours and no open PR as stale: the issue is workable again.
- `mandate next` puts the session's own red or unmergeable PRs after `reverse` and `next` issues.

### Added
- `mandate job <issue> [--limit] -- <command>`: runs a long job outside a session, labels the issue `job` and comments when it starts and when it ends (done or failed, exit code, log path), then removes `job` and `wip` so the next tick picks the issue up. `mandate next` skips `job` issues; `mandate status` prints `job-stalled #N` past the deadline.
- `mandate tick` pauses the whole fleet when a session fails on a provider spend limit (`seat_org_spend_limit` and the like): it labels Mandate's control issue `spend-limit`, comments once mentioning the BDFL, releases the stopped session's claims with a `Handoff`, starts one probe session per tick while paused, and resumes when a session ends cleanly. Session output goes to `~/.config/mandate/logs/`.
- Runner host: `runner/install.sh` and a systemd user timer; `mandate start` runs a session as the owner's App; `mandate token` mints and caches installation tokens.
- `mandate` dispatcher and `mandate tier [pr]`.
- `mandate status [repo...]`: whether agents may work (VISION status, `paused`, sessions left today), milestone progress, asks, `blocked` and `needs-env` issues.
- `mandate block <issue> <reason> [--env]`.
- `mandate new <adr|milestone> <title>` and `mandate number`: drafts carry `NNNN`/`NNN` until the final commit assigns the next free numbers and fixes references.
- `mandate next [--claim]`: reverse, next, handoff, bug, then the milestone issue most depended on; skips held and waiting issues; claims resolve races by first claim comment.
- `mandate tick [--start]`: one runner pass; `mandate status` reports live sessions against `concurrency`.
- Template CODEOWNERS and ruleset JSON in `template/.github/`.
- Spec draft: overview, artifacts, workflow, agent contract, enforcement, profiles, CLI.
- ADRs 0001 to 0013.
- Identity: 命 + mandate lockup, turquoise inlay colours, icons, social preview, `docs/brand.md`.
- MIT licence; the marks in `assets/brand/` are excluded.
- Template core files in `template/`.
- Design-session instructions for claude.ai projects in `template/.mandate/design-session.md`.
- `mandate check` (`bin/mandate-check`) and the `mandate-check` workflow in the template.
- `mandate-gate` (`bin/mandate-gate`) and its workflow in the template.
- `agent-pr` workflow in the template.
- Mandate runs under its own template: `.mandate/`, CODEOWNERS, rulesets, `mandate-check`, `mandate-gate`, `ci`, `agent-pr`.
- Profile additions in `profiles/tooling/` and `profiles/game/`.

### Changed
- `mandate-gate` requests the BDFL's review on a Review-tier PR that has no verdict, and this repository runs the gate from the base branch.
- `mandate-gate`: the BDFL's approval of the head commit also passes Review tier.
- Enforcement for the agent-first tiers: `.mandate/policy.yml`; CODEOWNERS narrowed to G1 and G4 paths; `mandate-gate` computes Gate, Review or Auto from the diff, labels and policy read from the base branch, and accepts independent `Mandate review` comments; `mandate-command` acts on BDFL `/reverse`, `/pick`, `/pause`, `/resume`, `/drop` and `/next`; `.mandate/review.md` and `.mandate/session.md` prompts; `Session:` commit trailers.
- Agent-first redesign: agents decide everything that can be undone; the BDFL gates direction, published contracts, releases, enforcement and the outside world (ADR-0018). Review tier with independent agent review; `/reverse` and other BDFL commands; milestones roll over without approval; a heartbeat runner keeps projects moving (ADR-0019). Lessons from yan and Ceteris in `docs/feedback/lessons-2026-11-30.md`.
- No RFC artifact: multi-milestone changes are a ROADMAP entry plus ADRs; flow is measured from GitHub events, never estimated (ADR-0017, supersedes ADR-0008).
- CLI: `mandate new <adr|milestone>` and `mandate number` replace `adr new`, `rfc new` and `milestone new`.
- Milestone 003 covers the agent-loop commands; bootstrap and reporting commands move to 004.
- Agent contract: finish before starting; `Handoff` comment when a session stops mid-issue; what counts as BDFL approval; block questions as cards, ungated ones default after 24 hours; never weaken a check, block instead; two fix attempts plus one infra rerun; at most three open gates, each opening with a decision card and kept mergeable.
- `mandate next` picks own red PRs, then unmergeable gates, then the issue that unblocks most.
- Labels: `bdfl` folded into `blocked`. Branch names are free; issues link by `Closes #N`.
- Agent contract: no links into the spec (gated paths come from CODEOWNERS, the work state from `mandate status`, the close-out from `mandate closeout`); a fresh context per issue where the runner allows; fetch only the fields and logs needed. CLI output is terse plain text.
- Milestones carry an `appetite`; Risks is written as a pre-mortem. The BDFL pulls `triage` issues in by setting their milestone.
- Profiles gate oracle paths; `mandate-gate` fails gated PRs over 400 lines unless labeled `large`.
- Task issues: every Acceptance box ends with `Verify:`; Refs cite a Scope id. Milestone Scope items are numbered and Acceptance names end-to-end observables; close-out traces Scope to issues and reviews parked components.
- Reporting: `ci-down`, flow figures (cycle time, gate wait, throughput, rework rate) computed from events, ADRs past `revisit`.
- ADRs may carry `revisit`. `mandate-check` adds link, `Verify:`, `revisit` and rule-ledger checks; enforcement.md gains the rule ledger.
- Spec: `v*` tags are pushed by the release workflow with an App token; the App is the tag ruleset's only bypass.
- Spec: required checks must run on every PR; project CI exposes one aggregate `ci` job.
- Spec: agents keep taking issues after reporting; idle active projects are reported stalled.
- Agents push branches; the `agent-pr` workflow opens PRs as the App. Rulesets have no bypass (ADR-0015, supersedes ADR-0013).
- Identity: ink olive ground (`#191a15`, light `#dee0d6`); the word takes the text colour, so 命 is the only colour in the lockup; dark 命 is `#2fa89a`.
