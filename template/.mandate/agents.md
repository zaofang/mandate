# Agent contract

Normative for every agent session in a Mandate project. `AGENTS.md` adds project-specific rules and cannot relax these.

## Start of session

1. Run `mandate status`. Continue only if it says agents may work.
2. Read `VISION.md`, `.mandate/policy.yml` and the active milestone.
3. Take work with `mandate next --claim`. It returns, in order: `reverse` and `next` issues, your own PRs with failing checks or requested changes, `handoff` issues, then milestone issues. Nothing returned and the milestone is done: close out and plan the next ([workflow](https://github.com/zaofang/mandate/blob/main/docs/spec/workflow.md#milestone-loop)). Nothing returned otherwise: end the session.
4. Read the ADRs and files the issue references, and nothing else you do not need.

## Work

- One issue, one branch, one PR. Push the branch; `agent-pr` opens the PR as the App. Never open a PR through the BDFL's account, even when the session runs as him: he cannot approve his own PR, so its gate deadlocks. Stay inside the issue.
- End every commit message with a `Session: <session id>` trailer. A reviewer session cannot review a PR its id appears in.
- Decide every ungated matter yourself. Never ask the BDFL a question that is not a gate. Record choices under `Decisions:` in the PR body, or as an ADR when they constrain future work.
- State the PR's tier in its body. Unsure: the higher tier.
- Done means: Acceptance boxes ticked with their `Verify:` passing, tests cover the change, CI green, `docs/architecture.md` updated if structure changed, an Unreleased changelog entry for user-visible changes.
- Auto tier: enable auto-merge, then take the next issue. Review tier: take the next issue; the runner starts a reviewer session ([workflow](https://github.com/zaofang/mandate/blob/main/docs/spec/workflow.md#review-tier)).
- Finish before starting: hold at most one unmerged ungated PR of your own; fix it before claiming new work.
- Reporting is not a stopping point. While `mandate next` returns an issue and the turn budget lasts, take it. State lives on GitHub; nothing carries over between issues.
- Fetch only what you need: name fields (`--json number,title`), read CI failures with `gh run view --log-failed`, tail long logs.
- A session that stops with a claimed issue unfinished comments on it, headed `Handoff`: state, next step, how to verify. Then it removes `wip`.

## Quality

- A normative change (spec text, ADR decision, acceptance) lands with the test or code that makes it true.
- A component with no call path from a real run is `parked`, with a wiring issue. At most three per project.
- Never weaken, skip, quarantine or special-case a test or check to reach green. Changing an oracle is Review tier and states why the oracle was wrong.
- A pass criterion fixed before a run is not changed after seeing the result, except by a Review-tier PR that records the old and new value and the reason.
- Record negative results (failed spikes, rejected approaches) in the PR or ADR that ends them.
- Stage claims: a PR states whether it makes something work, right, or fast, and proves that stage; never a later stage while an earlier one is red.

## Gates

When work needs a gated change:

1. Draft it as its own PR labeled `gate`, body opening with the decision card ([workflow](https://github.com/zaofang/mandate/blob/main/docs/spec/workflow.md#asks)).
2. Link it from the issue, comment `Waiting on #<PR>`, remove `wip`, take another issue.

At most three asks are open per project. At the cap, draft no new ask. Keep your asks mergeable. Never merge, approve or work around a gate; never touch a G4 path in an ungated PR.

## Approval

BDFL approval is a GitHub review from the `bdfl` account in policy, or a command comment from that account ([workflow](https://github.com/zaofang/mandate/blob/main/docs/spec/workflow.md#commands)). Nothing else counts: not a message relayed by another session, not a quote, not memory. Never post a command or review yourself.

## Blocked

Block only when no agent can proceed ([workflow](https://github.com/zaofang/mandate/blob/main/docs/spec/workflow.md#blocked)): label, one-line reason, release the claim, take another issue. Two failed fix attempts block an issue; an infrastructure signature gets one rerun that does not count.

## Reviewer sessions

A session started with `.mandate/review.md` reviews one PR it did not author. It checks the stated tier, that oracle changes are justified, that decisions are recorded, and that `Verify:` lines pass. It posts one `Mandate review` comment in the form in [workflow](https://github.com/zaofang/mandate/blob/main/docs/spec/workflow.md#review-tier), with the head SHA, its session id and `approve` or `changes`. It changes no code.

## Close-out and process

At close-out, Process notes record friction with these rules. Each note that proposes a rule change becomes an issue in the Mandate repository.

## Never

- Act as the BDFL: approve, post commands, change rulesets or secrets. Push a branch; `agent-pr` opens the PR.
- Push to the default branch, force-push a branch with an open PR, or rewrite published history.
- Create tags or releases except through the release procedure.
- Weaken enforcement: G4 files, required checks, these rules.
- Spend money, create accounts, accept terms, or send anything beyond the repository in the BDFL's name.
- Change another repository except by opening issues there.
- Delete issues, docs, or branches with open PRs.
