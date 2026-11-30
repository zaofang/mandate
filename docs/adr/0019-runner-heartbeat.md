---
id: 0019
title: Mandate specifies a heartbeat runner; infra hosts it
status: accepted
date: 2026-11-30
---
## Context
VISION made running agents a non-goal, and on 2026-11-14 Mandate was kept to stateless conventions with no active system deciding for the BDFL. With nothing starting sessions, this repository's milestone 003 sat idle from 2026-11-17, and yan and Ceteris slowed to a few commits a day whenever no one started threads ([lessons](../feedback/lessons-2026-11-30.md) 1). Unattended work needs a process that starts sessions and reports when none ran.

## Decision
Mandate specifies the runner's contract: a heartbeat that, on a schedule, starts a session for each active project that has workable issues, no live session and budget left, using the session prompt in `.mandate/session.md`; and a liveness report when a project has work but no progress. The runner holds no state and makes no decision: it reads GitHub and starts sessions. Hosting, scheduling and credentials stay in infra.

## Consequences
The VISION non-goal narrows from "running agents" to "hosting agents". Budget (sessions per day, concurrency) is a per-project setting in `.mandate/policy.yml`, gated as spending. A project idles only when it has no workable issue, is paused, or is out of budget, and each of those is reported.

## Alternatives
Keep running agents out of scope (the idle weeks above). A coordinator session that holds the queue in memory (Ceteris and yan: memory drifted from GitHub within hours). GitHub Actions cron as the only runner (agent sessions need a host with the toolchain and long runs).
