---
id: 0018
title: Agents decide everything that can be undone; the BDFL gates only what cannot
status: accepted
date: 2026-11-30
---
## Context
ADR-0004 gated vision, ADRs, milestone scope, public API, dependencies and releases, and ADR-0015 enforced that by path, with all of `.github/` gated. In yan, Ceteris and this repository the BDFL became the critical path of reversible work: CI fixes, action bumps, test cases, iteration caps, every milestone boundary ([lessons](../feedback/lessons-2026-11-30.md)). Decisions were produced faster than anyone could read them, so approving each one was a formality. The BDFL asked on 2026-11-30 for a framework that runs as unsupervised as possible while keeping the decisions agents cannot undo.

## Decision
Every change falls in one of three tiers.

- **Gate:** merges only with the BDFL's approval. Five classes: direction (vision, goals, non-goals, principles), published contracts (breaking changes to anything released or frozen), releases, enforcement (the rules and checks that hold the gates), and the outside world (money, accounts, licences, legal terms, anything sent beyond the repository).
- **Review:** merges on green after an independent agent review. Changes that weaken an oracle, supersede an accepted decision, change ungated CI, or exceed 400 lines.
- **Auto:** merges on green.

Milestone scope, roadmap, ADRs, dependencies under an allowed licence, unreleased API and ordinary CI are agent decisions. Agents record them; the digest lists them; the BDFL reverses any of them with one command. Milestones roll over without approval. Gated changes never default.

## Consequences
The BDFL's attention goes to five kinds of change and a weekly list of decisions he can reverse. Quality that his reviews used to promise must come from checks: oracle ratchets, independent review, normative-debt limits, rework figures. Enforcement keeps ADR-0015's mechanism but narrows CODEOWNERS from all of `.github/` to the files that hold the gates, so the App needs the workflows permission; secrets that can bypass a gate move to environments limited to the default branch. Supersedes ADR-0004 (gate list), ADR-0005 (pause at milestone end), ADR-0006 (handoff always gated), ADR-0009 (reporting) and ADR-0012 (App without workflows permission).

## Alternatives
Keep ADR-0004 and add standing approvals per project (Ceteris ADR 0355, yan's merge-after-card rule): each project relaxes differently and the relaxations conflict with the instructions files. Gate nothing and rely on reversal alone: a release, a published format or a licence change cannot be recalled. A configurable gate table per project (2026-11-12 Ceteris proposal 1): the default would still be the old list, and projects would carry the cost of choosing.
