# Profiles

The core applies to every project. A profile, set in `VISION.md` and `policy.yml`, adds contract checks, oracle defaults and a normative-debt measure.

## tooling

For zaofang projects. Rust unless an ADR says otherwise.

| Concern | Rule |
|---|---|
| Normative specs | `docs/spec/` is Auto while unreleased; a breaking change to a released spec version is G2. A spec statement lands with its conformance case ("case with row") |
| Dependencies | Auto when the licence is in `licences.allow` and `cargo deny check` passes; otherwise G5 |
| Contracts | `cargo semver-checks` against the last release of each published crate; a break is G2, additive changes Auto |
| Oracles | acceptance tests, golden files, conformance cases, listed under `oracles` |
| Normative debt | spec statements with no conformance case, plus ADR decisions with no implementing code |
| Acceptance | tests and checks named in the milestone, run end to end |

## game

For animal-spirits projects.

| Concern | Rule |
|---|---|
| Vision | `VISION.md` names Principles as Pillars; contradicting a pillar is G1 |
| Design docs | `docs/design/` Auto |
| Contracts | save format, mod or scripting API, data schemas: G2 once a build that reads them is released |
| Oracles | acceptance tests, golden files, replay fixtures, determinism hashes |
| Dependencies | engine and package manifests: Auto under the allowlist and audit; otherwise G5 |
| Data and assets | every asset and data source carries a licence record (REUSE or a sources manifest); `mandate-check` fails on unlicensed files; a source outside `licences.allow` is G5 |
| Taste | feel, art direction and tuning targets are agent decisions with the reason recorded; the BDFL reverses them like any other |
| Acceptance | milestone Acceptance includes a playable or runnable build an agent can start; the close-out links it; BDFL playtest notes, when given, become issues |
| Normative debt | design statements with no test, plus default-off switches older than one milestone |
