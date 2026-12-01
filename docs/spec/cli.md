# CLI

bash 5 over `git`, `gh`, `jq` and `yq` ([ADR-0016](../adr/0016-yq.md)). Git-style dispatch: `mandate <cmd>` runs `mandate-<cmd>` from `PATH`, so each command is one small script.

Output is plain text, one line per item, no banners or colour; success prints only the result. Output is read by agents, so every line costs tokens.

| Command | Effect |
|---|---|
| `mandate init <profile>` | Scaffold from the template, replacing `@BDFL` and the App id; create labels, rulesets, the squash message setting (PR commit messages), the control issue, topic `mandate`; run the canary; status inception |
| `mandate sync [--upgrade]` | Reapply template-managed files, labels and rulesets at the pinned version; `--upgrade` opens a G4 PR bumping `.mandate/version` |
| `mandate status [repo...]` | State, whether agents may work, budget left, ci-down, stalled, runner identity, agent PRs opened as the BDFL, active milestone progress, open asks, blocked and `needs-env` issues |
| `mandate next [--claim]` | Next workable issue: number, title, body; `--claim` labels it `wip` and comments the session id |
| `mandate next --review [--claim]` | Next PR waiting for a reviewer session: number, title, body; `--claim` comments the session id |
| `mandate job <issue> [--limit <N>m\|<N>h] [--log <file>] -- <command>` | Run a long job for an issue outside a session ([workflow](workflow.md#long-jobs)); prints the log path; exits with the command's status |
| `mandate tick [--start]` | One runner pass over every project ([workflow](workflow.md#runner)); prints one line per session or project, `review <repo> <pr> <session>`, `start <repo> <session>` or `skip <repo>: <reason>`, after `paused: spend limit` while the fleet is paused ([workflow](workflow.md#spend-limits)); `--start` pipes `.mandate/review.md` or `.mandate/session.md`, with the session id filled in, to `~/.config/mandate/start <repo> <session>`, which the runner host provides |
| `mandate start <repo> <session>` | Runner host's start hook: runs one Claude Code session on a fresh clone as the owner's App, prompt on stdin ([runner](../../runner/README.md)) |
| `mandate token <owner> [slug]` | Installation token for the owner's App from `~/.config/mandate/apps/<owner>.{id,pem}`; `get` makes it a git credential helper |
| `mandate tier [pr]` | The tier `mandate-gate` computes for a PR and why (`mandate-gate --explain`) |
| `mandate new <adr\|milestone> <title>` | Document from its template, numbered `NNNN` or `NNN`, on a new branch |
| `mandate number` | Replace `NNNN`/`NNN` placeholders with the next free numbers; run as the final commit after merging main |
| `mandate block <issue> <reason> [--env]` | Label `blocked` (or `needs-env`), comment, release the claim |
| `mandate closeout` | Verify the milestone is done or out of appetite; scaffold Review; close the GitHub milestone |
| `mandate plan` | Scaffold the next milestone from ROADMAP Next, `later` issues and the last Review |
| `mandate release <version>` | Open the release PR |
| `mandate handoff <file>` | Commit a design-session document as a PR at its paths' tier |
| `mandate digest [--since <date>] [--post]` | Cross-project report to stdout; `--post` opens the digest issue |
| `mandate check` | Lint ([enforcement](enforcement.md#mandate-check)); CI entry point |

## `mandate status`

Per repository, `repo` and `status` lines, then the health lines, then the rest:

- `ci-down #N <sha>`: the newest open PR last updated at least 10 minutes ago that still merges has no required check run on its head. Required checks are read from the default branch's rules.
- `stalled`: status `active`, `mandate next` has an issue, no claim comment and no agent-branch push in the last two hours.
- `job-stalled #N <title>`: an open `job` issue whose newest `Mandate job started` deadline has passed.
- `identity app|bdfl|<login>`: who made the newest agent-branch push, read from that push's workflow run. `bdfl` means a degraded runner.
- `bdfl-pr #N <title>`: an open PR authored by the BDFL's account whose commits carry a `Session:` line. An agent opened it as him, so he cannot approve it; close it and push the branch again for `agent-pr`.

## `mandate next`

Picks from the active milestone and from `reverse`, `next`, `handoff` and `bug` issues, skipping issues labeled `blocked`, `needs-env`, `gate` or `job`, issues labeled `wip` unless the claim is stale, and issues whose `Depends on #N` targets are open. A claim is stale when the issue has had no activity for the session timeout, two hours, and no open PR says `Closes #N`: its session died without a `Handoff`, so the issue is workable again and `--claim` claims it afresh. Order:

1. `reverse` issues, then `next` issues;
2. the session's own open PR with failing checks or requested changes, then its asks that are no longer mergeable;
3. `handoff` issues;
4. `bug` issues on `main`;
5. the workable milestone issue with the most open issues depending on it;
6. lowest issue number.

When normative debt is in its ratchet ([workflow](workflow.md#normative-debt)), only issues that reduce it are workable.

A session's own PR is one whose commits carry `Session: <id>` from `MANDATE_SESSION`; it is shown, not claimed. A failing `mandate-gate` check means the PR waits for review, so it does not count as failing.

`--claim` writes the label, then re-reads the issue; if another session's claim comment precedes its own, it releases and picks again.

A claim comment's first line is `Mandate claim`; a later line is `Session: <id>`, from `MANDATE_SESSION`. A claim older than two minutes is not a rival: the race is only between claims made together.

`--review` returns the oldest open, non-draft PR labeled `review` (set by `mandate-gate` on Review tier) that has no `Mandate review` verdict, `approve` or `changes`, naming its head from the PR author's account; has no live reviewer, meaning a claim comment younger than the session timeout and newer than every verdict; and has no commit with this session's `Session:` line. `--claim` posts the claim comment and resolves races as for issues; no `wip` label.
