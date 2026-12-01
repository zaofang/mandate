# Enforcement

Gates hold because GitHub refuses the merge, not because the contract asks. Four layers: identity, path gates, semantic gates, ratchets.

## Identity

One private GitHub App per owner (zaofang, animal-spirits, the BDFL's account), installed on Mandate repositories.

| Permission | Level |
|---|---|
| Contents | write |
| Pull requests | write |
| Issues | write |
| Workflows | write |
| Administration | none |

The runner starts every unattended session with App installation tokens. A session acting through the BDFL's account (an interactive claude.ai or Mac session) is a degraded runner: `mandate status` reports which identity a project's recent agent commits used, and the runner never starts one. A degraded runner still only pushes, so `agent-pr` opens its PRs as the App; `mandate status` names any open PR the BDFL's account authored that carries a `Session:` line.

Secrets that can pass a gate (the tag-bypass key used by `release.yml`) live in an environment limited to the default branch, so a workflow on an agent branch cannot read them.

## Agent PRs

Agents push branches; they never open PRs or submit reviews. The `agent-pr` workflow opens a PR as the App for every push to `agent/**` or `claude/**` if none is open, so every agent PR is authored by `<app>[bot]` and the BDFL can approve it; it assigns each PR to the BDFL and requests his review, so it appears in his own pull request views ([ADR-0015](../adr/0015-agent-prs-opened-by-app.md)).

A `push` runs the pushed branch's copy of a workflow, so no workflow triggered by `push` reads a secret. The push runs `agent-push`, which holds none; its completion triggers `agent-pr` through `workflow_run`, which always runs the default branch's copy. The App key is a secret of the `agent-pr` environment, whose deployment branches are the default branch only.

## Path gates

`.github/CODEOWNERS` assigns G1 and G4 paths to the BDFL. No catch-all.

```
/VISION.md                         @<bdfl>
/.mandate/policy.yml               @<bdfl>
/.mandate/version                  @<bdfl>
/.github/CODEOWNERS                @<bdfl>
/.github/rulesets/                 @<bdfl>
/.github/workflows/                @<bdfl>
# profile entries follow (G2 contract paths, if any are path-shaped)
```

Default-branch ruleset, committed as JSON in `.github/rulesets/`:

- Pull request required; required approvals 0; review from code owners required.
- Required checks: `mandate-check`, `mandate-gate`, `ci` (project CI's aggregate job). Each runs on `pull_request` and `merge_group`, so the merge queue can be turned on. A check that judges the PR rather than the code it merges (`mandate-gate`, a path guard, a sign-off or DCO check) skips its job on `merge_group` with `if: github.event_name != 'merge_group'`: a skipped job reports success, the PR passed the check before it was queued, and a check that never reports holds every queued PR. A queue's squash commit is authored by the PR opener, so a sign-off check run there would fail.
- Merge method from policy; linear history; no force push; no deletion.
- Stale approvals dismissed on push.
- No bypass actors.

Tag ruleset: `v*` tags only by the owner's App, through `release.yml`.

## Semantic gates

`mandate-gate` runs on `pull_request`, `pull_request_review` and `issue_comment` (and skips itself on `merge_group`), computes the PR's tier from its diff and labels, and fails until the tier is satisfied.

| Detector | Tier |
|---|---|
| G2: contract check (`cargo semver-checks` or the profile's equivalent) reports a break against the last release; a frozen name changes | Gate |
| G3: `release` label; released section of `CHANGELOG.md` changed; `version` field changed in `Cargo.toml` or `package.json` | Gate |
| G1, G4: a path owned in `CODEOWNERS`; `gate` label; `Tier: Gate` in the PR body | Gate |
| G5: new Cargo dependency whose licence expression has no branch inside `licences.allow` | Gate |
| Existing content under an `oracles` path changed or deleted; a line naming a listed tolerance changed | Review |
| A path under `instructions` changed, added or deleted | Review |
| An ADR with `supersedes:` | Review |
| More than 400 changed lines, lockfiles and generated files excluded | Review |

`CODEOWNERS` and `policy.yml` are read from the base branch, so a PR is judged by the rules it would change. Gate passes when the `bdfl` account has approved the head commit. Review passes when a `Mandate review` comment with `approve` names the head SHA and its session wrote none of the PR's commits ([workflow](workflow.md#review-tier)), or when the BDFL has approved the head commit. The gate labels a Review-tier PR `review`, and removes the label at any other tier, so the runner can start a reviewer session for it. The stated tier (`Tier:` line in the PR body) may be higher than detected, never lower. `mandate-gate --explain` prints the tier and each reason.

In the Mandate repository, `CODEOWNERS` also gates what holds every project's gates: `bin/mandate-check`, `bin/mandate-gate`, `bin/mandate-command`, `bin/mandate-main`, `template/.github/`, `template/.mandate/policy.yml` and `template/.mandate/version`. Its `instructions` add `template/CLAUDE.md`, `template/.mandate/` and `docs/spec/`. A reviewer session's approve never passes Gate.

## Ratchets

Checks that only move one way, run in `mandate-check`:

- Required checks named in the ruleset are jobs that run on every `pull_request` with no path or branch filter and on `merge_group`, and no other job in any workflow, whatever its trigger, can report the same name. A job name with an expression can report a check unless some literal part of it is not in the check's name.
- Test and case counts under `oracles` do not fall, except in a Review-tier PR.
- Normative debt per profile does not grow across two digests ([workflow](workflow.md#normative-debt)).
- At most three `parked` components.

## `mandate-check`

Run in CI on every PR:

- required files exist; front matter parses; status values are valid; `policy.yml` parses;
- ADR and milestone numbers are unique and contiguous; an ADR's `supersedes` names an existing ADR;
- an ADR's Decision is unchanged unless a newer ADR supersedes it;
- `CLAUDE.md` imports `.mandate/agents.md` and `AGENTS.md`, nothing else;
- `.mandate/agents.md` matches the pinned framework version;
- every ruleset with a pull request rule allows exactly the policy's `merge_method`;
- the required `ci` job is in the workflow named `ci`, which also runs on `push` and `schedule`;
- relative links in `docs/` resolve inside the repository; links to local paths fail;
- task issue templates give every Acceptance box a `Verify:`;
- every bullet under `Never` in the agent contract has a row in the rule ledger;
- the ratchets above;
- profile checks ([profiles](profiles.md)).

## `mandate-command`

Runs on `issue_comment` when the comment starts with `/`. Acts on [commands](workflow.md#commands) only when the comment author is the `bdfl` login in `policy.yml` on the default branch and the command is the comment's first word, and replies naming the action taken or why it was refused.

## `mandate-main`

Runs on `workflow_run` when `ci` completes on the default branch after a push or on its schedule. Red: it opens one `bug` issue titled `<branch> is red`, naming the commit and run, or comments on the open one. Green: it comments and closes that issue, which dates the restore.

## Rule ledger

What holds each rule. Enforced: GitHub refuses the violation. Partial: refused for some runners or paths. Contract: only the contract asks.

| Rule | Mechanism | Status | Hole |
|---|---|---|---|
| Act as the BDFL | `agent-pr` opens PRs as the App; the runner uses App tokens only; commands checked against `bdfl` login | Partial | A degraded runner acting through the BDFL's account can approve, post commands or open PRs as him; `mandate status` reports such PRs |
| Push to the default branch, force-push a branch with an open PR, or rewrite published history | Default-branch ruleset | Partial | Force-pushing an agent branch with an open PR is not refused |
| Create tags or releases except through the release procedure | Tag ruleset; bypass key in a `main`-only environment | Partial | A GitHub release on an existing tag is not refused |
| Weaken enforcement | CODEOWNERS on G4 paths, every workflow among them; `instructions` at Review; ratchets in `mandate-check` | Partial | Ratchets other than required-check jobs are not built; instruction text passes on an agent review |
| Spend money, create accounts, accept terms, or send anything beyond the repository | App has no access to payment or account systems; G5 detectors | Partial | A session with network access can reach outside services; licence detection covers Cargo only |
| Change another repository except by opening issues there | App installed only on Mandate repositories | Partial | Degraded runners reach every repository the BDFL can |
| Delete issues, docs, or branches with open PRs | Docs change only by PR; App has no administration permission | Partial | Branch deletion is not refused |
| Gate-passing secrets are read only by the default branch's workflows | App key in the `agent-pr` environment limited to the default branch; `agent-pr` runs on `workflow_run` | Enforced | Holds once the BDFL moves the key into the environment |
| Gated changes merge only with BDFL approval | Code-owner review; `mandate-gate`; every workflow code-owned and required-check names unique, so no job can stand in for a required check | Enforced | Detectors cover only what they test for |
| Review-tier changes get an independent review | `mandate-gate` | Partial | Reviewer and author share the App identity; independence rests on `Session:` lines, which a session could omit |
| An ADR's Decision is never edited | `mandate-check` | Enforced | |
| One issue per PR; stay inside the issue | | Contract | |
| Never weaken a test to reach green | Oracle ratchet; Review tier | Partial | Tests outside `oracles` paths |
