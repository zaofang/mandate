---
id: 0021
title: Provenance from trailers, not DCO
status: accepted
date: 2026-11-30
---
## Context
Squash merges wrote GitHub's default message, so no commit on `main` carried a `Session:` trailer ([audit](../feedback/audit-2026-11-30.md) gap 5): review independence, session yield and rework could not be traced from history. DCO sign-off was proposed as the provenance record (#35).

## Decision
A squash commit's message is the PR's commit messages (repository setting `squash_merge_commit_message: COMMIT_MESSAGES`), so `Session:` and `Co-Authored-By:` trailers reach `main`. The default branch ruleset allows exactly the policy's `merge_method`, checked by `mandate-check`. Mandate does not use DCO. A project that must use DCO sets `merge_method: merge`.

## Consequences
History names the session behind every change. Provenance is the App as author, the `Session:` trailer and `Co-Authored-By:`, not a certification. A project whose ruleset allows another merge method fails `mandate-check` until the two agree.

## Alternatives
DCO sign-off on agent commits: a sign-off is a person's certification under the Developer Certificate of Origin, which a session cannot give. Merge commits everywhere: keeps trailers without a setting but makes `main` history non-linear for every project.
