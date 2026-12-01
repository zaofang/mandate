# Workflow

## Bootstrap

1. The BDFL creates the repository, installs the owner's App, sets the topic `mandate` and the App secrets (agents have no administration access).
2. One initial commit goes to `main`; the only push to the default branch ever allowed.
3. An agent runs `mandate init <profile>`: template files, labels, rulesets, the control issue, a canary workflow run on a PR.
4. The agent opens the inception PR: `VISION.md` (G1) drafted from the BDFL's handoff, with `.mandate/policy.yml` (G4) in the same PR. Everything else (roadmap, first milestone, ADRs) is Auto and follows.
5. The BDFL merges it. The project is active.

A project cannot leave inception until the canary has run, so every required check is known to report.

## Runner

The runner is a scheduled process in infra ([ADR-0019](../adr/0019-runner-heartbeat.md)). Every tick (default 30 minutes), for each project found by topic `mandate` on the owners in `~/.config/mandate/owners`:

1. Skip it unless `mandate status` says agents may work: active or maintenance, not paused, budget left.
2. Skip it if neither `mandate next` nor `mandate next --review` returns anything.
3. Skip it if it already runs `concurrency` live sessions (policy).
4. If `mandate next --review` returns a PR, start a reviewer session with the prompt in `.mandate/review.md`; it counts against `concurrency` and the budget like any session.
5. If it still runs fewer than `concurrency` and `mandate next` returns an issue, start a session with the prompt in `.mandate/session.md`.

Every session is authenticated as the owner's App, never as the BDFL. [`runner/`](../../runner/README.md) sets up any Linux host with systemd as the runner.

The runner holds no state. Live sessions are counted from claim comments younger than the session timeout, two hours. Sessions spent today are counted from claim comments; at `sessions_per_day` the project is out of budget until the next day.

A session works issues until `mandate next` is empty, its turn limit is reached, or its context is spent ([agents](agents.md)), then ends. The next tick starts a fresh one.

### Spend limits

A provider limit outside Mandate (an organisation spend limit, an exhausted quota) stops every project at once. The runner keeps each session's output in `~/.config/mandate/logs/<session>.log`.

- A session that exits non-zero with a spend-limit error in its last 20 lines pauses the fleet: the runner labels Mandate's control issue `spend-limit` and comments once, mentioning the BDFL, with the error, the time and the session. Signatures are built in; `~/.config/mandate/spend-signatures` (one extended regex per line) replaces them.
- It releases that session's claims: each `wip` issue whose newest claim is the session's gets a `Handoff` comment and loses `wip`.
- While the label is on, each tick starts one session for the whole fleet as a probe and skips every other project.
- The first session that exits cleanly removes the label and comments that the fleet resumed.

## Long jobs

Work that outlives a session (a calibration, a long benchmark) runs as a job on a machine that has what it needs: `mandate job <issue> [--limit <N>m|<N>h] -- <command>`, under the host's keep-awake tool if it sleeps.

- At start it labels the issue `job` and comments `Mandate job started` with the command, host, log path and deadline (start plus the limit, default 24 hours). `mandate next` skips `job` issues.
- When the command exits, on any exit code or signal, it comments `Mandate job done` or `Mandate job failed` with the exit code and log path, and removes `job` and `wip`.
- The next tick returns the issue through `mandate next`; a fresh session reads the finish comment and takes the next step, which the issue names. No session stays alive to wait.
- A `job` issue past its deadline is `job-stalled` in `mandate status`: its host or wrapper died.

## Queue

GitHub issues are the only queue. `mandate next` orders it ([cli](cli.md#mandate-next)). No other document lists open work: no tracker issue with checkboxes, no queue in memory.

Sources of issues, all Auto:

- Decomposition of the active milestone's Scope.
- Discovered work: in scope, an issue in the active milestone; out of scope, an issue with no milestone, labeled `later`.
- `bug` reports, failed checks on `main`, dependency alerts. `ci` runs again on `main` after every merge and nightly; a red run opens one `bug` issue naming the commit ([enforcement](enforcement.md#mandate-main)), and its first fix is reverting that commit.
- `/reverse` commands ([reversal](#reversal)).
- Process notes from close-outs.

## Milestone loop

1. **Plan.** An agent writes the next milestone file from `ROADMAP.md` Next, `later` issues and the last Review, merges it (Auto), creates the GitHub milestone `NNN <title>` and decomposes Scope into issues.
2. **Execute.** Sessions pull issues; one PR per issue.
3. **Close out.** When every issue is closed or the appetite has run out, an agent fills Review (Shipped, Deviations, Process notes), checks Acceptance, lists parked components and default-off switches, updates `ROADMAP.md`, closes the GitHub milestone, and opens a release PR if one is due (G3). One Auto PR.
4. **Roll.** Step 1 starts in the same session. The BDFL is notified on the control issue; `/reverse` on the new milestone PR replans it.

When `ROADMAP.md` is empty, agents derive Next from `VISION.md` goals and success criteria not yet met. When none are left, they open a G1 PR proposing maintenance or new goals, and the project works only `bug` and `later` issues meanwhile.

A component merged with no call path from a real run is `parked`: its PR says so and opens a wiring issue. At most three are parked per project. A wiring PR includes a test with the component switched on.

## Decisions

A decision is a choice between alternatives that a later reader could question.

- Recorded in the PR body under `Decisions:`, one line each, or as an ADR when it constrains future work beyond one PR.
- An ADR lands in the PR that implements it, or names the open issue it unblocks in the active milestone. No speculative ADRs.
- Status is derived: merged means in force; a newer ADR's `supersedes:` marks the old one.
- Taste (feel, art direction, tuning targets) is decided like any other matter, with the reason recorded.

## Asks

An ask is anything that waits on the BDFL. Only gated changes are asks.

- A gated change is a PR labeled `gate` whose body opens with a decision card: what is approved, in at most five lines; options if any, the recommended one first, one line of consequence each.
- Approval is the BDFL's GitHub review. `/pick N` on the PR makes the agent revise it to option N; approval follows on the revised PR.
- Something only the BDFL can do (an account, a payment, a licence acceptance) is an issue labeled `gate`, assigned to him, with the same card.
- At most three asks are open per project. At the cap, agents draft no new ask and take other work.
- Asks never default. Work that depends on an ask waits; all other work continues.
- Agents keep their asks mergeable: after each merge to `main`, they merge `main` into them.

## Review tier

A Review-tier PR needs an approving review from a reviewer session: a fresh session that did not author any commit in the PR, started by the runner with the review prompt in `.mandate/review.md`. It takes the PR with `mandate next --review --claim`. The reviewer posts one PR comment in the form below. `mandate-gate` passes the Review requirement when such an `approve` names the head SHA (at least seven characters), was posted by the PR author's account or the BDFL, and its session id appears in no `Session:` line of the PR's commits. A `Mandate review` comment re-runs the PR's failed gate runs.

```
Mandate review
Head: <head SHA>
Session: <reviewer session id>
Verdict: approve | changes

<reasons, one line each>
```

 Two `changes` verdicts on one PR make it `stuck`, which counts as a block for its issue.

## Blocked

Blocked means no agent can proceed: a step a runner refuses, a missing machine or service (`needs-env`), or acceptance that cannot be met as written.

- Label the issue `blocked` or `needs-env`, comment one line naming what is missing, release the claim, take other work.
- A `needs-env` issue is also an infra request: the digest lists them, grouped by capability.
- Two failed fix attempts on one issue block it. A failure matching an infrastructure signature in `AGENTS.md` gets one rerun, which does not count.
- An ungated question is never a block: decide it.

## Reversal

Every agent decision can be reversed by the BDFL.

- `/reverse` on a merged PR, an ADR's PR or a milestone PR opens an issue labeled `reverse`, first in `mandate next`. The agent reverts or supersedes the change, Auto unless the revert itself touches a gate.
- `/reverse <reason>` carries the reason into the new issue and, when the change was an ADR, into the superseding ADR.

## Commands

The BDFL steers by commenting from his own account. The `mandate-command` workflow acts only on comments whose author is the `bdfl` login in policy; any other author is ignored.

| Command | Where | Effect |
|---|---|---|
| `/reverse [reason]` | merged PR | opens a `reverse` issue |
| `/pick N` | gated PR | agent revises the PR to option N |
| `/pause`, `/resume` | control issue | sets or clears `paused` |
| `/drop` | issue or open PR | closes it as not planned; agents do not reopen it |
| `/next <title>` | control issue | opens an issue labeled `next` with the title and the comment's further lines, first in the queue |

Agents never post commands.

## Labels

| Label | Meaning | Set by |
|---|---|---|
| `gate` | Ask waiting on the BDFL | agents, CI |
| `blocked` | No agent can proceed; comment names why | agents |
| `needs-env` | Needs a machine, service or capability agents lack | agents |
| `wip` | Claimed by a session | agents |
| `job` | A long job runs for the issue outside a session | `mandate job` |
| `later` | Out-of-scope discovery, for a future milestone | agents |
| `reverse` | Reversal requested by the BDFL | `mandate-command` |
| `parked` | Merged component with no call path yet | agents |
| `bug` | Defect | anyone |
| `release` | Release PR | agents |
| `handoff` | Issue carrying a design-session document | BDFL |
| `paused` | Control issue: project paused | `mandate-command` |
| `control` | The project's control issue, one per project | `mandate init` |
| `spend-limit` | Mandate's control issue: fleet paused on a provider spend limit | runner |
| `next` | Issue the BDFL asked for with `/next` | `mandate-command` |
| `digest` | Framework repo only: weekly digest | runner |

## Branches and PRs

- Branch names are free; runners may pin them. The issue link is `Closes #N` in the PR body.
- A commit's sessions are its lines `Session: <id>`, anywhere in its message: GitHub appends `Co-authored-by:` to a squash in a paragraph of its own, so on `main` they are not git trailers.
- One issue per PR. Body: `Closes #N`, tier, summary, `Decisions:` lines, how it was verified, stage claimed.
- Titles follow Conventional Commits; `!` marks breaking.
- Squash merge unless policy sets another method. A squash commit's message is the PR's commit messages, so `Session:` lines reach `main`; no DCO ([ADR-0021](../adr/0021-provenance-without-dco.md)).
- A PR has one tier. An implementation that needs a gated change waits for that change; the agent takes other work.
- Merge on green with auto-merge, or through the merge queue where the plan offers one, so each merge is tested against the `main` it lands on.
- An ungated PR open for more than 48 hours without progress is closed and its issue re-queued.
- Numbers (ADR, milestone, spec rows) are assigned by `mandate number` in the final commit after merging `main`.

## Releases

G3. An agent opens the release PR when the BDFL asks with `/next`, or at a close-out whose milestone ships user-visible changes and the policy's release cadence is due.

1. `mandate release <version>`: version bump and the Unreleased section moved under the version, labeled `release` and `gate`.
2. On merge, the release workflow tags `v<version>` and creates the GitHub release from the changelog section, using a key held in an environment limited to `main`.

Versioning is SemVer.

## Handoff

A design session in claude.ai ends with complete documents ([design-session](../../.mandate/design-session.md)). The BDFL pastes them into an issue labeled `handoff`; an agent commits them verbatim, assigning numbers, in a PR whose tier follows the paths it touches. Only `VISION.md` handoffs are gated.

## Reporting

| Event | Channel |
|---|---|
| Ask opened | Review request or assignment; GitHub Mobile push |
| Project stalled, ci-down, or out of budget | Comment on the control issue mentioning the BDFL |
| Milestone rolled | Comment on the control issue |
| Weekly | Digest issue in the Mandate repository mentioning the BDFL |

A project is **ci-down** when its last required-check run is older than its last push to a PR. **Stalled**: active, `mandate next` has an issue, and the last agent activity is older than 2 hours; or a `job` issue past its deadline. Both are reported before anything else.

`mandate digest` reports per project, in order:

1. ci-down, stalled, out of budget, paused.
2. Open asks, oldest first, with age and mergeable state.
3. Decisions made in the period: milestone plans, ADRs, dependency additions, oracle changes, Review-tier merges. One line each, linked, so `/reverse` is one tap away.
4. `blocked` and `needs-env` issues, grouped by cause.
5. Milestone progress, parked components, normative debt.
6. Flow figures.

Flow figures are computed from GitHub events only, never entered:

| Figure | Definition |
|---|---|
| Cycle time | claim comment to merge, per issue; median and 85th percentile |
| Ask wait | ask opened to BDFL answer; median and oldest |
| Throughput | issues closed per week |
| Rework rate | share of merged PRs followed within 14 days by a `fix:` or revert PR touching the same files |
| Reversal rate | `/reverse` commands per agent decision |
| Session yield | merged PRs per session started |

Every figure carries the commit and date it was computed at. The runner posts the digest weekly; it opens a new issue labeled `digest` and closes the previous one.

## Normative debt

Normative statements (spec rows, ADR decisions, acceptance boxes) with no test or code that implements them are normative debt. `mandate digest` counts them per profile ([profiles](profiles.md)). When debt grows across two consecutive digests, agents stop adding normative text in that project and work only on reducing it until it falls below the earlier figure.
