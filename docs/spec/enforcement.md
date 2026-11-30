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

The runner starts every unattended session with App installation tokens. A session acting through the BDFL's account (an interactive claude.ai or Mac session) is a degraded runner: `mandate status` reports which identity a project's recent agent commits used, and the runner never starts one.

Secrets that can pass a gate (the tag-bypass key used by `release.yml`) live in an environment limited to the default branch, so a workflow on an agent branch cannot read them.

## Agent PRs

Agents push branches; they never open PRs or submit reviews. The `agent-pr` workflow opens a PR as the App for every push to `agent/**` or `claude/**` if none is open, so every agent PR is authored by `<app>[bot]` and the BDFL can approve it ([ADR-0015](../adr/0015-agent-prs-opened-by-app.md)).

## Path gates

`.github/CODEOWNERS` assigns G1 and G4 paths to the BDFL. No catch-all.

```
/VISION.md                         @<bdfl>
/CLAUDE.md                         @<bdfl>
/.mandate/                         @<bdfl>
/.github/CODEOWNERS                @<bdfl>
/.github/rulesets/                 @<bdfl>
/.github/workflows/mandate-*.yml   @<bdfl>
/.github/workflows/agent-pr.yml    @<bdfl>
/.github/workflows/release.yml     @<bdfl>
# profile entries follow (G2 contract paths, if any are path-shaped)
```

Default-branch ruleset, committed as JSON in `.github/rulesets/`:

- Pull request required; required approvals 0; review from code owners required.
- Required checks: `mandate-check`, `mandate-gate`, `ci` (project CI's aggregate job).
- Merge method from policy; linear history; no force push; no deletion.
- Stale approvals dismissed on push.
- No bypass actors.

Tag ruleset: `v*` tags only by the owner's App, through `release.yml`.

## Semantic gates

`mandate-gate` runs on `pull_request`, `pull_request_review` and `issue_comment`, computes the PR's tier from its diff and labels, and fails until the tier is satisfied.

| Detector | Tier |
|---|---|
| G2: contract check (`cargo semver-checks` or the profile's equivalent) reports a break against the last release; a frozen name changes | Gate |
| G3: `release` label; released section of `CHANGELOG.md` changed; version field changed | Gate |
| G5: new dependency or data source whose licence is not in `licences.allow`; `budget` raised | Gate |
| Existing content under an `oracles` path changed or deleted; a listed tolerance loosened | Review |
| An ADR with `supersedes:` | Review |
| Workflow file changed outside G4 | Review |
| More than 400 changed lines, lockfiles and generated files excluded | Review |

Gate passes when the `bdfl` account has approved the head commit. Review passes when a `Mandate review` comment with `approve` names the head SHA and its author session did not author the PR's commits ([workflow](workflow.md#review-tier)). The stated tier in the PR body may be higher than detected, never lower.

## Ratchets

Checks that only move one way, run in `mandate-check`:

- Required checks named in the ruleset are jobs that run on every `pull_request` with no path or branch filter.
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
- relative links in `docs/` resolve inside the repository; links to local paths fail;
- task issue templates give every Acceptance box a `Verify:`;
- every bullet under `Never` in the agent contract has a row in the rule ledger;
- the ratchets above;
- profile checks ([profiles](profiles.md)).

## `mandate-command`

Runs on `issue_comment`. Acts on [commands](workflow.md#commands) only when the comment author is the `bdfl` login in policy, and records each executed command as a reply naming the action taken.

## Rule ledger

What holds each rule. Enforced: GitHub refuses the violation. Partial: refused for some runners or paths. Contract: only the contract asks.

| Rule | Mechanism | Status | Hole |
|---|---|---|---|
| Act as the BDFL | `agent-pr` opens PRs as the App; the runner uses App tokens only; commands checked against `bdfl` login | Partial | A degraded runner acting through the BDFL's account can approve or post commands |
| Push to the default branch, force-push a branch with an open PR, or rewrite published history | Default-branch ruleset | Partial | Force-pushing an agent branch with an open PR is not refused |
| Create tags or releases except through the release procedure | Tag ruleset; bypass key in a `main`-only environment | Partial | A GitHub release on an existing tag is not refused |
| Weaken enforcement | CODEOWNERS on G4 paths; ratchets in `mandate-check` | Partial | Workflows outside G4 can be weakened in a Review-tier PR |
| Spend money, create accounts, accept terms, or send anything beyond the repository | App has no access to payment or account systems; G5 detectors | Partial | A session with network access can reach outside services |
| Change another repository except by opening issues there | App installed only on Mandate repositories | Partial | Degraded runners reach every repository the BDFL can |
| Delete issues, docs, or branches with open PRs | Docs change only by PR; App has no administration permission | Partial | Branch deletion is not refused |
| Gated changes merge only with BDFL approval | Code-owner review; `mandate-gate` | Enforced | Detectors cover only what they test for |
| Review-tier changes get an independent review | `mandate-gate` | Partial | Reviewer and author share the App identity; independence rests on session ids |
| An ADR's Decision is never edited | `mandate-check` | Enforced | |
| One issue per PR; stay inside the issue | | Contract | |
| Never weaken a test to reach green | Oracle ratchet; Review tier | Partial | Tests outside `oracles` paths |
