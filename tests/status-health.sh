#!/usr/bin/env bash
# Tests for the identity, ci-down and stalled lines of mandate status, with gh serving fixtures through jq.
set -uo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
failures=0
stub=$(mktemp -d)
fix=$(mktemp -d)
export PATH=$stub:$PATH FIX=$fix
unset GITHUB_REPOSITORY MANDATE_SESSION

check() { # check name want got
  if [[ $3 == "$2" ]]; then echo "ok   $1"; else echo "FAIL $1: expected [$2], got [$3]"; failures=$((failures + 1)); fi
}

cat >"$stub/gh" <<'SH'
#!/usr/bin/env bash
jqx=. path=
while (($#)); do
  case $1 in api) ;; --jq) jqx=$2; shift ;; -X | -f | -H) shift ;; *) path=$1 ;; esac
  shift
done
case $path in
  repos/o/r/contents/VISION.md) printf -- '---\nname: p\nstatus: %s\n---\n' "$STATUS"; exit 0 ;;
  repos/o/r/contents/.mandate/policy.yml) printf 'bdfl: b\nbudget:\n  sessions_per_day: 12\n  concurrency: 2\n'; exit 0 ;;
  repos/o/r) f='{"default_branch": "main"}' ;;
  repos/o/r/rules/branches/main) f='[{"type": "required_status_checks", "parameters": {"required_status_checks": [{"context": "mandate-gate"}, {"context": "ci"}]}}]' ;;
  "repos/o/r/actions/runs?event=push"*) f=$(cat "$FIX/runs.json" 2>/dev/null || echo '{"workflow_runs": []}') ;;
  "repos/o/r/pulls?state=open&sort=updated"*) f=$(cat "$FIX/pulls.json" 2>/dev/null || echo '[]') ;;
  "repos/o/r/pulls?state=open&per_page=100") f='[]' ;;
  repos/o/r/pulls/*) n=${path#repos/o/r/pulls/}; f=$(jq ".[] | select(.number == $n)" "$FIX/pulls.json") ;;
  repos/o/r/commits/*/check-runs*) c=${path#repos/o/r/commits/}; f=$(cat "$FIX/checks-${c%%/*}.json" 2>/dev/null || echo '{"check_runs": []}') ;;
  "repos/o/r/issues?state=open&per_page=100&page=1") f=$(cat "$FIX/issues.json" 2>/dev/null || echo '[]') ;;
  repos/o/r/issues/[0-9]*) n=${path#repos/o/r/issues/}; f=$(jq ".[] | select(.number == ${n%%/*})" "$FIX/issues.json") ;;
  *labels=control,paused*) f='[]' ;;
  search/issues) f='{"items": []}' ;;
  "repos/o/r/issues/comments?"*"&page=1") f=$(cat "$FIX/comments.json" 2>/dev/null || echo '[]') ;;
  *) f='[]' ;;
esac
jq -r "$jqx" <<<"$f"
SH
chmod +x "$stub/gh"

ago() { jq -rn --argjson s "$1" 'now - $s | todate'; }
run() { # run <workflow run actor> <seconds ago>: one agent-branch push run
  printf '{"workflow_runs": [{"head_branch": "claude/x", "actor": {"login": "%s"}, "created_at": "%s"}, {"head_branch": "main", "actor": {"login": "z"}, "created_at": "%s"}]}' \
    "$1" "$(ago "$2")" "$(ago 0)" >"$fix/runs.json"
}
pr() { # pr <number> <seconds since update> [mergeable_state]
  jq -n --argjson n "$1" --arg at "$(ago "$2")" --arg m "${3:-clean}" '[{number: $n, updated_at: $at, mergeable_state: $m, head: {sha: "abc1234567"}}]' >"$fix/pulls.json"
}
work() { echo '[{"number": 7, "title": "bug", "labels": [{"name": "bug"}]}]' >"$fix/issues.json"; }
reset() { rm -f "$fix"/*.json; }
health() { STATUS=${1:-active} "$root/bin/mandate" status o/r | grep -E '^(identity|ci-down|stalled)'; }

reset; run 'app[bot]' 60; check "pushes by the App" "identity app" "$(health)"
reset; run b 60; check "pushes through the BDFL's account" "identity bdfl" "$(health)"
reset; run someone 60; check "pushes by another account" "identity someone" "$(health)"
reset; check "no agent push, nothing to report" "" "$(health maintenance)"

reset; run 'app[bot]' 60; pr 5 1200; check "no required check on the newest PR" $'ci-down #5 abc1234: no required check ran\nidentity app' "$(health)"
reset; run 'app[bot]' 60; pr 5 1200; echo '{"check_runs": [{"name": "pushed"}]}' >"$fix/checks-abc1234567.json"
check "a non-required check does not count" $'ci-down #5 abc1234: no required check ran\nidentity app' "$(health)"
reset; run 'app[bot]' 60; pr 5 1200; echo '{"check_runs": [{"name": "ci"}]}' >"$fix/checks-abc1234567.json"; check "required check ran" "identity app" "$(health)"
reset; run 'app[bot]' 60; pr 5 60; check "a fresh PR is not judged yet" "identity app" "$(health)"
reset; run 'app[bot]' 60; pr 5 1200 dirty; check "a conflicted PR runs no checks" "identity app" "$(health)"

reset; work; run 'app[bot]' 10800; check "work waits, no activity for three hours" 1 "$(health | grep -c '^stalled: work waits, last agent push 20')"
reset; work; run 'app[bot]' 600; check "recent push is not stalled" "identity app" "$(health)"
reset; run 'app[bot]' 10800; check "no work is not stalled" "identity app" "$(health)"
reset; work; run 'app[bot]' 10800; check "paused or archived is not stalled" "identity app" "$(health archived)"
reset; work; run 'app[bot]' 10800; printf '[{"body": "Mandate claim\\nSession: s1", "created_at": "%s"}]' "$(ago 60)" >"$fix/comments.json"
check "a live claim is not stalled" "identity app" "$(health)"

rm -rf "$stub" "$fix"
exit $((failures > 0))
