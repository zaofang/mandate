#!/usr/bin/env bash
# Tests for bin/mandate-check. Each case copies template/ into a scratch repo, mutates it, and expects pass or fail.
set -uo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
check=$root/bin/mandate-check
export MANDATE_SOURCE=$root
failures=0

project() {
  dir=$(mktemp -d)
  cp -R "$root/template/." "$dir"
  cat >"$dir/.github/workflows/stubs.yml" <<'YML'
name: ci
on:
  pull_request:
  merge_group:
  push:
    branches: [main]
  schedule:
    - cron: '0 4 * * *'
jobs:
  ci:
    runs-on: ubuntu-latest
    steps: [{run: "true"}]
YML
  sed -i 's/^name: <project>$/name: demo/' "$dir/VISION.md"
  git -C "$dir" init -q && git -C "$dir" add -A && git -C "$dir" -c user.name=t -c user.email=t@t commit -qm base
}

adr() { printf -- '---\nid: %s\ntitle: t\nstatus: %s\ndate: 2026-11-12\n---\n## Context\n## Decision\n%s\n## Consequences\n## Alternatives\n' "$1" "$2" "$3" >"$dir/docs/adr/$1-t.md"; }

expect() { # expect pass|fail name [base]
  local want=$1 name=$2 got
  (cd "$dir" && bash "$check" ${3:+"$3"} >/dev/null 2>&1) && got=pass || got=fail
  if [[ $got == "$want" ]]; then echo "ok   $name"; else echo "FAIL $name: expected $want, got $got"; failures=$((failures + 1)); fi
  rm -rf "$dir"
}

project; expect pass "template passes"
project; rm "$dir/.mandate/policy.yml"; expect fail "missing policy.yml"
project; sed -i 's/concurrency: 2/concurrency: 0/' "$dir/.mandate/policy.yml"; expect fail "policy budget not positive"
project; sed -i 's/^bdfl: BDFL$/bdfl: ""/' "$dir/.mandate/policy.yml"; expect fail "policy without bdfl"
project; sed -i 's/^instructions:$/instructions: CLAUDE.md\nx:/' "$dir/.mandate/policy.yml"; expect fail "policy instructions not a list"
project; rm "$dir/ROADMAP.md"; expect fail "missing required file"
project; sed -i 's/^status: inception$/status: sleeping/' "$dir/VISION.md"; expect fail "invalid VISION status"
project; sed -i 's/^profile: tooling$/profile: web/' "$dir/VISION.md"; expect fail "invalid profile"
project; adr 0001 accepted a; adr 0002 accepted b; expect pass "contiguous ADRs"
project; adr 0001 accepted a; adr 0003 accepted b; expect fail "gap in ADR numbers"
project; adr 0001 proposed a; expect fail "invalid ADR status"
project; adr 0001 "superseded by 0002" a; adr 0002 accepted b; expect pass "superseded ADR"
project; adr 0001 accepted a; git -C "$dir" add -A; git -C "$dir" -c user.name=t -c user.email=t@t commit -qm adr; adr 0001 accepted changed; expect fail "edited Decision" HEAD
project; adr 0001 accepted a; git -C "$dir" add -A; git -C "$dir" -c user.name=t -c user.email=t@t commit -qm adr; adr 0001 "superseded by 0002" a; adr 0002 accepted b; expect pass "supersession keeps Decision" HEAD
project; adr 0001 accepted "uses <app>[bot]"; git -C "$dir" add -A; git -C "$dir" -c user.name=t -c user.email=t@t commit -qm adr; expect pass "unchanged Decision with brackets" HEAD
project; printf '@AGENTS.md\n' >"$dir/CLAUDE.md"; expect fail "CLAUDE.md imports"
project; echo extra >>"$dir/.mandate/agents.md"; expect fail "contract drift"
project; rm "$dir/.github/workflows/stubs.yml"; expect fail "required check without job"
project; sed -i 's/^  pull_request:$/  pull_request:\n    paths: [src\/**]/' "$dir/.github/workflows/stubs.yml"; expect fail "required check path-filtered"
project; sed -i '/^  schedule:$/,+1d' "$dir/.github/workflows/stubs.yml"; expect fail "ci not run nightly"
project; sed -i '/^  merge_group:$/d' "$dir/.github/workflows/stubs.yml"; expect fail "ci not run on merge_group"
project; sed -i '/^  merge_group:$/d' "$dir/.github/workflows/mandate-gate.yml"; expect fail "mandate-gate not run on merge_group"
project; sed -i '/^  merge_group:$/d' "$dir/.github/workflows/mandate-check.yml"; expect fail "mandate-check not run on merge_group"
project; sed -i 's/^name: ci$/name: tests/' "$dir/.github/workflows/stubs.yml"; expect fail "ci job outside the ci workflow"

# The ruleset allows exactly the policy's merge method.
methods() { jq --argjson m "$1" '(.rules[] | select(.type == "pull_request") | .parameters) |= if $m == null then del(.allowed_merge_methods) else .allowed_merge_methods = $m end' \
  "$dir/.github/rulesets/main.json" >"$dir/m.json" && mv "$dir/m.json" "$dir/.github/rulesets/main.json"; }
project; methods '["squash", "merge"]'; expect fail "ruleset allows a second merge method"
project; methods null; expect fail "ruleset allows every merge method"
project; sed -i 's/^merge_method: squash$/merge_method: merge/' "$dir/.mandate/policy.yml"; expect fail "policy merge, ruleset squash"
project; sed -i 's/^merge_method: squash$/merge_method: merge/' "$dir/.mandate/policy.yml"; methods '["merge"]'; expect pass "policy and ruleset both merge"

# A second job that could report a required check's name.
job() { printf 'name: %s\non: %s\njobs:\n  %s:\n    name: "%s"\n    runs-on: ubuntu-latest\n    steps: [{run: "true"}]\n' "$1" "$2" "$1" "$3" >"$dir/.github/workflows/$1.yml"; }
project; job extra pull_request mandate-gate; expect fail "duplicate required check"
project; job extra push mandate-check; expect fail "duplicate required check on push"
project; job extra pull_request ci; expect fail "duplicate ci"
project; job extra pull_request "\${{ 'mandate-gate' }}"; expect fail "expression name could be a required check"
project; job extra pull_request "mandate-\${{ matrix.x }}"; expect fail "partial expression name could be a required check"
project; job extra pull_request "test (\${{ matrix.os }})"; expect pass "expression name that cannot be a required check"
project; job extra pull_request "ci-\${{ matrix.os }}"; expect pass "literal part outside every required check"

exit $((failures > 0))
