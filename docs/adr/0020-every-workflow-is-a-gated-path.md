---
id: 0020
title: Every workflow is a gated path
status: accepted
date: 2026-11-30
# revisit: GitHub's handling of duplicate required-check names recorded from a canary (#95)
---
## Context
[ADR-0018](0018-agent-first-authority.md) narrowed CODEOWNERS to the files that hold the gates and left other workflows at Review tier. A required check is matched by its name and the GitHub Actions app only, so any job in any workflow, on any trigger, can report `mandate-gate`, `mandate-check` or `ci` for a PR's head ([audit](../feedback/audit-2026-11-30.md) gap 3). Whether GitHub then lets the look-alike satisfy the check is not documented and was not recorded from a canary. Review tier is enforced by `mandate-gate`, the check a look-alike would replace.

## Decision
Every workflow file holds a gate, so CODEOWNERS owns all of `.github/workflows/` and every workflow change is G4. `mandate-check` also fails when more than one job could report a required check's name.

## Consequences
A project CI change waits for the BDFL's review. A look-alike job cannot merge without it, whatever GitHub does with duplicate names, and `mandate-check` names the duplicate before he reviews. The "workflow changed outside G4" Review detector has nothing left to detect and is removed.

## Alternatives
The `mandate-check` refusal alone (holds only if GitHub requires every run of a required name to pass). Organization rulesets that require the Mandate workflows from a pinned ref (not available to every plan; the repository rulesets stay). Pinning the required check to an app (already done: the rulesets name the Actions app, which every workflow shares).
