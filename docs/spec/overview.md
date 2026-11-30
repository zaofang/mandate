# Overview

Normative.

## Purpose

A process in which AI agents build and run software projects unattended, and one human architect, the BDFL, decides only what cannot be undone. It fixes who decides what, where state lives, how work keeps moving without anyone starting it, and how the BDFL sees and reverses what agents decided.

## Principles

1. **Reversibility sets authority.** Agents decide anything a later PR can undo. The BDFL decides what cannot be recalled once it lands ([ADR-0018](../adr/0018-agent-first-authority.md)).
2. **Decide, record, continue.** No agent waits on the BDFL for an ungated matter. It decides, records the decision, and the BDFL may reverse it later.
3. **Liveness is specified.** A heartbeat starts sessions; idle projects are reported, not discovered ([ADR-0019](../adr/0019-runner-heartbeat.md)).
4. **GitHub is the only state.** Issues, PRs and files in the repository. Status is derived from them, never typed by hand. No session keeps a queue in memory.
5. **Checks hold rules; prose explains them.** A rule without a mechanism is listed as such in the [rule ledger](enforcement.md#rule-ledger).
6. **A decision lands with what makes it true.** Normative text merges with the code or test that implements it; normative debt has a ratchet.
7. **Agents work where agents run.** A step that needs a particular machine or person is a reported gap, not a process step.

## Roles

| Role | Who | Responsible for |
|---|---|---|
| BDFL | Antonio | Gated changes; reversing agent decisions; budget |
| Agent | Sessions acting as the owner's GitHub App | Everything else: planning, decisions, implementation, review, upkeep |
| Runner | A scheduled process in infra | Starting sessions and reporting liveness ([workflow](workflow.md#runner)) |

There is no coordinator role. A chat session that relays between the BDFL and agents passes information; it never approves, and it holds no state the repository lacks.

## Tiers

Every change is in one tier. Unsure: the higher one.

| Tier | Merges when | Who decides |
|---|---|---|
| Gate | BDFL approval and green checks | BDFL |
| Review | an independent agent review approves and checks are green | agents |
| Auto | checks are green | agents |

### Gate

| Class | Covers |
|---|---|
| G1 Direction | `VISION.md`: premise, goals, non-goals, success criteria, principles, status |
| G2 Published contracts | A breaking change to anything released or frozen: public API of a released version, file and save formats, wire protocols, names listed as frozen in `.mandate/policy.yml` |
| G3 Releases | Release PRs, version fields, tags, published packages and builds |
| G4 Enforcement | What decides who can merge what: `.mandate/policy.yml`, `.mandate/version`, CODEOWNERS, rulesets, every workflow, runner credentials and permissions |
| G5 Outside world | Spending (budget increases, paid services), accounts, the project's licence, dependencies or data outside the licence allowlist, accepting terms, anything sent beyond the repository in the BDFL's name |

G4 exists so agents cannot remove the other gates. It covers the files that decide merges, not all of `.github/` or the text that instructs agents ([ADR-0022](../adr/0022-gate-who-can-merge.md)).

### Review

- Weakening an oracle: editing or deleting an existing test, golden file or conformance case, or loosening a tolerance listed in policy.
- Superseding an accepted ADR.
- Changing a file that instructs agents, listed under `instructions` in policy: `CLAUDE.md`, the contract and prompts under `.mandate/`.
- More than 400 changed lines, lockfiles and generated files excluded.

### Auto

Everything else, including milestone scope, `ROADMAP.md`, ADRs, `AGENTS.md`, dependencies under an allowed licence, unreleased and additive API, new tests and cases, docs and code.

Agent decisions in Review and Auto are listed in the digest with a reverse command ([workflow](workflow.md#reversal)).

## Lifecycle

```mermaid
stateDiagram-v2
  [*] --> inception
  inception --> active: BDFL merges VISION.md
  active --> paused: /pause or budget spent
  paused --> active: /resume or budget renewed
  active --> maintenance: BDFL
  maintenance --> active: BDFL
  maintenance --> archived: BDFL
  archived --> [*]
```

| State | Agents may | Leaves when |
|---|---|---|
| inception | draft `VISION.md` from a handoff; set up the repository | BDFL merges `VISION.md` with status active |
| active | everything in Review and Auto; draft gated PRs | BDFL pauses or changes status |
| paused | finish open PRs; claim nothing | `/resume` or new budget |
| maintenance | fix `bug` issues; dependency updates; no milestones | BDFL changes status |
| archived | nothing | never |

Status is in `VISION.md`. Paused is derived: the `paused` label on the project's control issue, or no budget left ([workflow](workflow.md#runner)). Milestone boundaries never pause a project.
