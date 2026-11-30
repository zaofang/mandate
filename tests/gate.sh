#!/usr/bin/env bash
# Tests for bin/mandate-gate with gh stubbed. Stub inputs: LABELS, BODY, COMMENTS (base64 bodies, space-separated), REVIEW (BDFL review state).
set -uo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
failures=0
stub=$(mktemp -d)
cat >"$stub/gh" <<'SH'
#!/usr/bin/env bash
printf '%s\n' "$*" >>"$GH_LOG"
case "$*" in
  *issues/1/labels*) printf '%s\n' ${LABELS:-} ;;
  *issues/1/comments*) printf '%s\n' ${COMMENTS:-} ;;
  *"pulls/1 --jq .body"*) printf '%s\n' "${BODY:-}" ;;
  *"pulls/1 --jq .user.login"*) echo 'app[bot]' ;;
  *pulls/1/reviews*) printf '%s\n' "${REVIEW:-}" ;;
esac
exit 0
SH
chmod +x "$stub/gh"
export GH_LOG=$stub/log PATH=$stub:$PATH GITHUB_REPOSITORY=o/r GITHUB_EVENT_NAME=pull_request PR=1 HEAD_SHA=abc BASE_REF=base

commit() { git -C "$dir" add -A && git -C "$dir" -c user.name=t -c user.email=t@t commit -qm "$1"; }

project() {
  dir=$(mktemp -d)
  cp -R "$root/template/." "$dir"
  printf '\n## [0.1.0] - 2026-11-12\n\n### Added\n- First.\n' >>"$dir/CHANGELOG.md"
  mkdir -p "$dir/tests" "$dir/src"
  echo 'check one' >"$dir/tests/one.sh"
  echo 'const TOL: f64 = 1e-9;' >"$dir/src/x.rs"
  sed -i 's/^tolerances: \[\]$/tolerances: [src\/x.rs:TOL]/' "$dir/.mandate/policy.yml"
  git -C "$dir" init -q && commit base && git -C "$dir" branch -q base
}

result() { # tier of the current project, or open/blocked when $1 is "run"
  if [[ ${1:-} == run ]]; then
    (cd "$dir" && bash "$root/bin/mandate-gate" >/dev/null 2>&1) && echo open || echo blocked
  else
    (cd "$dir" && bash "$root/bin/mandate-gate" --explain 2>/dev/null | head -n1)
  fi
}

expect() { # expect <Auto|Review|Gate|open|blocked> name
  local want=$1 name=$2 got
  case $want in open | blocked) got=$(result run) ;; *) got=$(result) ;; esac
  if [[ $got == "$want" ]]; then echo "ok   $name"; else echo "FAIL $name: expected $want, got $got"; failures=$((failures + 1)); fi
  rm -rf "$dir"
}

review() { # review <head> <session> <verdict>: one base64 comment
  printf 'Mandate review\nHead: %s\nSession: %s\nVerdict: %s\n\nok\n' "$1" "$2" "$3" | base64 -w0
}

# Auto
project; echo x >"$dir/README.md"; commit change; expect Auto "ordinary change"
project; echo x >"$dir/README.md"; commit change; expect open "Auto passes"
project; sed -i 's/^## Unreleased$/## Unreleased\n\n### Added\n- New./' "$dir/CHANGELOG.md"; commit change; expect Auto "Unreleased entry"
project; echo 'check two' >"$dir/tests/two.sh"; commit change; expect Auto "new test"
project; echo '# note' >>"$dir/ROADMAP.md"; commit change; expect Auto "roadmap edit"

# Gate
project; sed -i 's/^- First\.$/- First, reworded./' "$dir/CHANGELOG.md"; commit change; expect Gate "released section edited"
project; echo x >"$dir/README.md"; commit change; LABELS=release expect Gate "release label"
project; echo x >"$dir/README.md"; commit change; LABELS="bug gate" expect Gate "gate label"
project; echo x >>"$dir/VISION.md"; commit change; expect Gate "VISION.md"
project; sed -i 's/sessions_per_day: 12/sessions_per_day: 50/' "$dir/.mandate/policy.yml"; commit change; expect Gate "policy.yml"
project; echo x >>"$dir/.github/workflows/mandate-gate.yml"; commit change; expect Gate "enforcement workflow"
project; echo x >>"$dir/.github/workflows/mandate-gate.yml"; commit change; expect blocked "Gate waits for approval"
project; echo x >"$dir/README.md"; commit change; BODY=$'Closes #2\nTier: Gate' expect Gate "stated Gate"
project; echo x >"$dir/.mandate/version"; commit change; expect Gate ".mandate/version"
project; echo x >>"$dir/.github/CODEOWNERS"; commit change; HEAD_SHA=$(git -C "$dir" rev-parse HEAD) COMMENTS=$(review "$(git -C "$dir" rev-parse HEAD)" r1 approve) expect blocked "reviewer approve cannot pass Gate"
project; echo x >>"$dir/.mandate/policy.yml"; echo x >>"$dir/.mandate/session.md"; commit change; HEAD_SHA=$(git -C "$dir" rev-parse HEAD) COMMENTS=$(review "$(git -C "$dir" rev-parse HEAD)" r1 approve) expect blocked "gated path beside an instruction file stays Gate"

# Review
project; echo x >>"$dir/.mandate/agents.md"; commit change; expect Review "agent contract"
project; echo x >>"$dir/CLAUDE.md"; commit change; expect Review "CLAUDE.md"
project; rm "$dir/.mandate/review.md"; commit change; expect Review "prompt deleted"
project; echo x >>"$dir/.mandate/session.md"; commit change; expect blocked "instruction file waits for a reviewer"
project; echo x >>"$dir/.mandate/session.md"; commit change; HEAD_SHA=$(git -C "$dir" rev-parse HEAD) COMMENTS=$(review "$(git -C "$dir" rev-parse HEAD)" r1 approve) expect open "reviewer approve passes an instruction file"
project; echo x >"$dir/CLAUDE.md.bak"; commit change; expect Auto "path sharing an instruction prefix"
project; echo 'check one, looser' >"$dir/tests/one.sh"; commit change; expect Review "oracle edited"
project; rm "$dir/tests/one.sh"; commit change; expect Review "oracle deleted"
project; echo 'check two' >>"$dir/tests/one.sh"; commit change; expect Auto "case appended to an oracle"
project; printf 'check zero\n' | cat - "$dir/tests/one.sh" >"$dir/t" && mv "$dir/t" "$dir/tests/one.sh"; commit change; expect Auto "case inserted into an oracle"
project; printf 'check one\n\n' >"$dir/tests/one.sh"; echo 'check two' >>"$dir/tests/one.sh"; git -C "$dir" add -A; git -C "$dir" -c user.name=t -c user.email=t@t commit -qm base2; git -C "$dir" branch -qf base
sed -i '2d' "$dir/tests/one.sh"; commit change; expect Review "blank line removed from an oracle"
project; git -C "$dir" mv tests/one.sh tests/uno.sh; commit change; expect Review "oracle moved"
project; sed -i 's/1e-9/1e-3/' "$dir/src/x.rs"; commit change; expect Review "tolerance changed"
project; printf 'name: ci\non: pull_request\n' >"$dir/.github/workflows/ci.yml"; commit change; expect Gate "project workflow"
project; printf -- '---\nid: 0002\nsupersedes: 0001\n---\n' >"$dir/docs/adr/0002-x.md"; commit change; expect Review "superseding ADR"
project; seq 401 >"$dir/big.txt"; commit change; expect Review "over 400 lines"
project; seq 401 >"$dir/Cargo.lock"; commit change; expect Auto "lockfile lines not counted"
project; echo x >"$dir/README.md"; commit change; BODY='Tier: Review' expect Review "stated Review"

# Review verdicts
project; echo x >"$dir/tests/one.sh"; commit change; REVIEW=APPROVED expect open "BDFL approval passes Review"
project; echo x >>"$dir/VISION.md"; commit change; REVIEW=APPROVED expect open "BDFL approval passes Gate"
project; echo x >"$dir/tests/one.sh"; commit change; expect blocked "Review waits for a reviewer"
project; echo x >"$dir/tests/one.sh"; commit change; HEAD_SHA=$(git -C "$dir" rev-parse HEAD) COMMENTS=$(review "$(git -C "$dir" rev-parse HEAD)" r1 approve) expect open "independent approve passes"
project; echo x >"$dir/tests/one.sh"; commit change; HEAD_SHA=$(git -C "$dir" rev-parse HEAD) COMMENTS=$(review "$(git -C "$dir" rev-parse HEAD)" r1 changes) expect blocked "changes verdict"
project; echo x >"$dir/tests/one.sh"; commit change; HEAD_SHA=$(git -C "$dir" rev-parse HEAD) COMMENTS=$(review 0123456789abcdef r1 approve) expect blocked "approve of another head"
project; echo x >"$dir/tests/one.sh"; git -C "$dir" add -A; git -C "$dir" -c user.name=t -c user.email=t@t commit -qm $'change\n\nSession: s1'
HEAD_SHA=$(git -C "$dir" rev-parse HEAD) COMMENTS=$(review "$(git -C "$dir" rev-parse HEAD)" s1 approve) expect blocked "author session cannot review"
project; echo x >"$dir/tests/one.sh"; git -C "$dir" add -A; git -C "$dir" -c user.name=t -c user.email=t@t commit -qm $'change\n\nSession: s1\nCo-Authored-By: a <a@a>\n\nCo-authored-by: b <b@b>'
HEAD_SHA=$(git -C "$dir" rev-parse HEAD) COMMENTS=$(review "$(git -C "$dir" rev-parse HEAD)" s1 approve) expect blocked "author session outside the trailer block cannot review"

requested() { grep -c 'pulls/1/requested_reviewers' "$GH_LOG"; }
: >"$GH_LOG"; project; echo x >"$dir/tests/one.sh"; commit change; expect blocked "Review without a verdict"
if [[ $(requested) == 0 ]]; then echo "ok   Review leaves the BDFL out"; else echo "FAIL Review leaves the BDFL out"; failures=$((failures + 1)); fi
if grep -q 'POST repos/o/r/issues/1/labels -f labels\[\]=review' "$GH_LOG"; then echo "ok   Review labels the PR review"; else echo "FAIL Review labels the PR review"; failures=$((failures + 1)); fi
: >"$GH_LOG"; project; echo x >"$dir/tests/one.sh"; commit change; REVIEW=APPROVED expect open "Review approved by the BDFL"
if [[ $(requested) == 0 ]]; then echo "ok   approved Review requests nobody"; else echo "FAIL approved Review requests nobody"; failures=$((failures + 1)); fi
: >"$GH_LOG"; project; echo x >"$dir/README.md"; commit change; expect open "Auto passes"
if grep -q 'DELETE repos/o/r/issues/1/labels/review' "$GH_LOG"; then echo "ok   Auto drops the review label"; else echo "FAIL Auto drops the review label"; failures=$((failures + 1)); fi

rm -rf "$stub"
exit $((failures > 0))
