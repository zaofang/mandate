---
id: 004
title: Runner and CLI
status: active
appetite: 1 week
---
## Goal
A runner on agent-1 that starts sessions on this repository every tick, and the commands those sessions use to take, finish and block work without the BDFL.

## Scope
- S1 `bin/mandate` dispatcher: `mandate <cmd>` runs `mandate-<cmd>` from `PATH`.
- S2 `mandate tier [pr]`: the tier and reasons from `mandate-gate --explain`.
- S3 `mandate status`: whether agents may work (VISION status, `paused` on the control issue, budget from claim comments), active milestone progress, open asks, `blocked` and `needs-env` issues.
- S4 `mandate next [--claim]`: the order in `docs/spec/cli.md`, `Depends on #N`, and the claim race.
- S5 `mandate block <issue> <reason> [--env]`.
- S6 `mandate new <adr|milestone> <title>` and `mandate number`.
- S7 `mandate tick [--start]`: one runner pass over the projects with topic `mandate` for the owners in `~/.config/mandate/owners`, honouring budget and concurrency.
- S8 The control issue for this repository, labeled `control` (#78).
- Tests for each command against a stubbed `gh` and scratch git repositories.

## Out of scope
- Hosting the runner (systemd timer, App tokens on agent-1): infra, requested from this milestone as a `needs-env` issue.
- `mandate init`, `sync`, `closeout`, `plan`, `release`, `handoff`, `digest`: milestone 005.
- Pilots on yan or Ceteris.

## Acceptance
- A session started by `mandate tick --start` on this repository claims an issue with `mandate next --claim`, opens a PR through `agent-pr`, and the PR merges at its tier without the BDFL unless it is Gate.
- Two sessions claiming at once end with one claim each on different issues.
- `mandate status` reports `paused` within one tick of `/pause` on the control issue, and `mandate tick` starts nothing for it.

## Risks
- The runner needs App tokens on agent-1; until infra provides them, sessions run through the BDFL's account, which `mandate-gate` cannot tell apart from him.
- Auto-merge is off for this repository, so Auto-tier PRs wait for someone to press merge.
- Claim comments are the only session record; a session that dies without a `Handoff` leaves a stale `wip` until the session timeout.

## Review
Filled at close-out.

### Shipped

### Deviations

### Process notes
