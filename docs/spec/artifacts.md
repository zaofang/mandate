# Artifacts

Every project repository carries the files below. Front matter is YAML. Numbers are zero-padded and assigned last by `mandate number`.

## Layout

| Path | Tier | Purpose |
|---|---|---|
| `VISION.md` | Gate (G1) | Premise, goals, non-goals, success criteria, principles; profile and status |
| `ROADMAP.md` | Auto | Future intent only |
| `AGENTS.md` | Auto | Project-specific agent instructions: commands, conventions, infrastructure signatures |
| `CLAUDE.md` | Gate (G4) | Imports only: `@.mandate/agents.md` then `@AGENTS.md` |
| `README.md` | Auto | Public description |
| `CHANGELOG.md` | Unreleased: Auto; released sections: Gate (G3) | Keep a Changelog format |
| `docs/architecture.md` | Auto | Current structure; must agree with ADRs in force |
| `docs/adr/NNNN-slug.md` | Auto; superseding: Review | One decision each |
| `docs/milestones/NNN-slug.md` | Auto | Scope and review of one milestone |
| `.mandate/policy.yml` | Gate (G4, G5) | Project settings that hold gates and budget |
| `.mandate/agents.md` | Gate (G4) | Framework agent contract at the pinned version; managed by `mandate sync` |
| `.mandate/session.md` | Gate (G4) | Prompt the runner starts sessions with |
| `.mandate/review.md` | Gate (G4) | Prompt for Review-tier reviewer sessions |
| `.mandate/version` | Gate (G4) | Pinned framework version |
| `.mandate/design-session.md` | Gate (G4) | claude.ai project instructions for design sessions |
| `.mandate/templates/` | Gate (G4) | ADR, milestone and task issue templates; managed by `mandate sync` |
| `.github/CODEOWNERS`, `.github/rulesets/` | Gate (G4) | Path gates and branch rules |
| `.github/workflows/mandate-*.yml`, `agent-pr.yml`, `agent-push.yml`, `release.yml` | Gate (G4) | Enforcement and release workflows |
| `.github/workflows/` (other) | Review | Project CI |

Profiles add paths ([profiles](profiles.md)). No status field is kept by hand except `VISION.md` status; everything else is derived from git and GitHub.

## VISION.md

```markdown
---
name: <project>
profile: tooling | game
status: inception | active | maintenance | archived
---
# <Project>

## Premise
What it is and why it should exist. One paragraph.

## Goals
## Non-goals
## Success criteria
Observable outcomes that would mean the project worked. Agents plan from these when the roadmap is empty.

## Principles
Three to five constraints that settle trade-offs. The game profile names this section Pillars.
```

## .mandate/policy.yml

```yaml
bdfl: <github login>          # the only account whose reviews and commands count
profile: tooling | game
budget:
  sessions_per_day: 12
  concurrency: 2
  turns_per_session: 200
merge_method: squash          # squash | merge
release_cadence: on-request   # on-request | per-milestone
licences:
  allow: [MIT, Apache-2.0, BSD-2-Clause, BSD-3-Clause, ISC, Zlib, Unicode-3.0, CC-BY-4.0]
oracles:                      # editing or deleting existing content here is Review tier
  - tests/
tolerances:                   # constants whose loosening is Review tier, as path:name
  - crates/x/src/lib.rs:TOL
contracts:                    # G2 once released; additive changes are Auto
  - path: crates/x/src/lib.rs
    released_by: cargo-semver-checks
frozen_names: []              # G2 at any time
needs_env_signatures: []      # optional: runner refusals recognized as needs-env
```

Raising any `budget` value or widening `licences.allow` is G5. Any other edit is G4.

## ROADMAP.md

```markdown
# Roadmap

Future intent. Past and current milestones are in docs/milestones/.

## Next
- <theme>: <one line, naming the VISION goal or success criterion it serves>

## Later
- <theme>: <one line>
```

## ADR

```markdown
---
id: NNNN
title: <the decision, stated>
date: YYYY-MM-DD
supersedes: NNNN            # optional
revisit: YYYY-MM-DD | <observable condition>   # optional
---
## Context
## Decision
## Consequences
## Alternatives
```

- Merged means in force. There is no proposed status; a rejected proposal is a closed PR.
- An ADR's Decision is never edited; a new ADR supersedes it (Review tier).
- Lands with the code or test that implements it, or names the open issue it unblocks ([workflow](workflow.md#decisions)).
- `docs/architecture.md` is updated in the same PR when the decision changes structure.

## Milestone

One coherent increment, typically 3 to 12 issues and at most two weeks of appetite.

```markdown
---
id: NNN
title: <short>
appetite: <days>
---
## Goal
One sentence, naming the VISION goal or success criterion it advances.

## Scope
Deliverables, each verifiable, numbered `S1`, `S2`, ...

## Out of scope

## Acceptance
Observables from an end-to-end run, not "tests pass". Each with `Verify:`.

## Risks
It is the end of this milestone and it failed. Why?

## Review
Filled at close-out.

### Shipped
### Deviations
### Process notes
```

Active means its GitHub milestone is open. When the appetite runs out, agents close out with what shipped; unfinished Scope goes under Deviations and back to `later` or the next milestone.

## Task issue

```markdown
## Goal
## Acceptance
- [ ] <checkable>. Verify: <command, test name or observable>
## Constraints
## Refs
Milestone, `Scope: S<n>` or `Scope: discovered`, ADRs. `Depends on #N` lines are honored by `mandate next`.
## Model
Optional: the model class a runner should use.
```

Every Acceptance box ends with `Verify:` naming a check an agent can run. A box no agent can check is rewritten until one can, or the issue is `needs-env`.
