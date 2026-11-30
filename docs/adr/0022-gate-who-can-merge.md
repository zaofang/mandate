---
id: 0022
title: G4 gates the files that decide who can merge what; agent instructions are Review
status: accepted
date: 2026-11-30
---
## Context
ADR-0018 gated enforcement as "the rules and checks that hold the gates", which CODEOWNERS read as all of `.mandate/`, `CLAUDE.md`, and in this repository the template prompts and the spec files `overview.md`, `agents.md` and `enforcement.md`. Of the 45 commits on `main` up to 2026-11-30, 26 touched a gated path; 7 of those touched only instruction text (contract, prompts, spec). The BDFL asked on 2026-11-30 for Mandate to need his approval less.

## Decision
G4 covers the files that decide who can merge what: `.mandate/policy.yml`, `.mandate/version`, CODEOWNERS, rulesets and every workflow, and in this repository the gate code (`bin/mandate-check`, `bin/mandate-gate`, `bin/mandate-command`, `bin/mandate-main`, `template/.github/`, `template/.mandate/policy.yml`, `template/.mandate/version`). Files that instruct agents are listed under `instructions` in the policy; changing one is Review, so it merges only after an independent reviewer session approves. A reviewer session never passes a Gate-tier PR.

## Consequences
In a project, `.mandate/agents.md` must match the pinned version and `CLAUDE.md` may only import it and `AGENTS.md` (`mandate-check`), so the contract still changes there only through a gated version bump. In this repository a contract or prompt change merges on review and reaches projects only through a release (G3) and that bump (G4). The gate code of this repository stays gated, because its own `mandate-gate` runs from the default branch. The `instructions` list itself is policy, so shrinking it is G4.

## Alternatives
Keep ADR-0018's reading: approval on prompt and spec text the checks already pin. Make instruction files Auto: an agent could rewrite another agent's prompt with no second reader. Gate this repository's code only at release time by running its own gate from the last release: fewer approvals here, but no release exists yet and a weakened gate would judge every PR until the next one.
