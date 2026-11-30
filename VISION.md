---
name: mandate
profile: tooling
status: active
---
# Mandate 命

## Premise
One architect, many repositories, AI agents doing the work unattended. Without a fixed process, project state lives in chat history, agents wait on decisions nobody needs to make, and work stops when nobody starts a session. Mandate fixes where state lives, which few decisions the architect keeps, and how work keeps moving, so agents run projects end to end and the architect steps in only for what cannot be undone.

## Goals
- Every zaofang and animal-spirits project is started, run and released under one process.
- Agents work unattended: a project with workable issues and budget always has progress.
- The BDFL decides only direction, published contracts, releases, enforcement and the outside world, and can reverse any agent decision with one command.
- The BDFL can see every project's state, pending asks and recent agent decisions from a phone.

## Non-goals
- Teams, permission models, or roles beyond BDFL, agent and runner.
- Hosting agents: machines, sandboxes, schedulers and credentials belong to infra. Mandate specifies what the runner does, not where it runs.
- A general product for others. Published openly, built for one user.
- Estimates entered by anyone: points, velocity, burndown. Flow is measured from GitHub events only.

## Success criteria
- A new project goes from idea to agents working its first milestone after one design session and one approved `VISION.md`.
- Over a month of operation, no gated change merges without BDFL approval, and no active project with workable issues goes 24 hours without a merge.
- The BDFL spends no time on ungated matters unless he chooses to reverse one.
- Fewer than one in ten agent decisions is reversed.

## Principles
- Reversibility sets authority: agents decide what can be undone.
- Files over tools: state is plain text in git and GitHub; nothing else holds it.
- Gates are enforced by GitHub, not by trust.
- Small commands over `git` and `gh`.
