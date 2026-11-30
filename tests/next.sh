#!/usr/bin/env bash
# Tests for mandate next with gh stubbed.
set -uo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
failures=0
stub=$(mktemp -d)
export PATH=$stub:$PATH GH_LOG=$stub/log
unset GITHUB_REPOSITORY

check() { # check name want got
  if [[ $3 == "$2" ]]; then echo "ok   $1"; else echo "FAIL $1: expected [$2], got [$3]"; failures=$((failures + 1)); fi
}

# next: gh serves fixtures through jq, as gh --jq does; claimed issues gain wip
fix=$(mktemp -d)
cat >"$stub/gh" <<'SH'
#!/usr/bin/env bash
printf '%s\n' "$*" >>"$GH_LOG"
jqx=. method=GET path=
while (($#)); do
  case $1 in api) ;; -X) method=$2; shift ;; --jq) jqx=$2; shift ;; -f | -H) shift ;; *) path=$1 ;; esac
  shift
done
case "$method $path" in
  "GET repos/o/r/issues?state=open&per_page=100&page=1")
    f=$(jq --slurpfile w "$FIX/wip" 'map(if (.number as $n | $w | index($n)) then .labels += [{"name": "wip"}] else . end)' "$FIX/issues.json") ;;
  "GET repos/o/r/issues?"*) f='[]' ;;
  POST\ repos/o/r/issues/*/labels) n=${path#repos/o/r/issues/}; echo "${n%/labels}" >>"$FIX/wip"; f='{}' ;;
  POST\ repos/o/r/issues/*/comments) f='{"id": 200, "created_at": "2026-11-30T12:00:10Z"}' ;;
  GET\ repos/o/r/issues/*/comments*) n=${path#repos/o/r/issues/}; n=${n%%/*}
    f=$(cat "$FIX/comments-$n.json" 2>/dev/null || echo '[{"id": 200, "body": "Mandate claim\nSession: s"}]') ;;
  GET\ repos/o/r/issues/*) n=${path#repos/o/r/issues/}; f=$(jq ".[] | select(.number == $n)" "$FIX/issues.json") ;;
  "GET repos/o/r/pulls?state=open&per_page=100") f=$(cat "$FIX/pulls.json" 2>/dev/null || echo '[]') ;;
  GET\ repos/o/r/pulls/*/commits*) n=${path#repos/o/r/pulls/}; f=$(cat "$FIX/commits-${n%%/*}.json") ;;
  GET\ repos/o/r/pulls/*/reviews) n=${path#repos/o/r/pulls/}; f=$(cat "$FIX/reviews-${n%%/*}.json" 2>/dev/null || echo '[]') ;;
  GET\ repos/o/r/pulls/*) n=${path#repos/o/r/pulls/}; f=$(jq ".[] | select(.number == $n)" "$FIX/pulls.json") ;;
  GET\ repos/o/r/commits/*) c=${path#repos/o/r/commits/}; f=$(cat "$FIX/checks-${c%%/*}.json" 2>/dev/null || echo '{"check_runs": []}') ;;
  *) f='{}' ;;
esac
jq -r "$jqx" <<<"$f"
SH
chmod +x "$stub/gh"
export GITHUB_REPOSITORY=o/r FIX=$fix MANDATE_SESSION=s
m='"milestone": {"title": "004"}'
cat >"$fix/issues.json" <<JSON
[
  {"number": 1, "title": "after 9", "body": "Depends on #9", "labels": [], $m},
  {"number": 2, "title": "bug", "labels": [{"name": "bug"}]},
  {"number": 3, "title": "handoff", "labels": [{"name": "handoff"}]},
  {"number": 4, "title": "next", "labels": [{"name": "next"}]},
  {"number": 5, "title": "reverse", "body": "Reverse #60", "labels": [{"name": "reverse"}]},
  {"number": 6, "title": "plain", "labels": [], $m},
  {"number": 8, "title": "two wait", "labels": [], $m},
  {"number": 9, "title": "one waits", "labels": [], $m},
  {"number": 10, "title": "after 8", "body": "Depends on #8", "labels": [], $m},
  {"number": 11, "title": "also after 8", "body": "x\nDepends on #8\n", "labels": [], $m},
  {"number": 12, "title": "gated", "labels": [{"name": "gate"}], $m},
  {"number": 13, "title": "blocked", "labels": [{"name": "blocked"}], $m},
  {"number": 14, "title": "later", "labels": [{"name": "later"}]},
  {"number": 15, "title": "a PR", "labels": [{"name": "bug"}], "pull_request": {}},
  {"number": 16, "title": "env", "labels": [{"name": "needs-env"}, {"name": "bug"}]},
  {"number": 17, "title": "stuck PR", "labels": [], "pull_request": {}}
]
JSON
: >"$fix/wip"
check "next shows number, title, body" $'#5 reverse\n\nReverse #60' "$("$root/bin/mandate" next)"
order=$(for _ in 1 2 3 4 5 6 7 8; do "$root/bin/mandate" next --claim | head -n1 | cut -d' ' -f1; done | xargs)
check "next order and skips" "#5 #4 #3 #2 #8 #9 #6" "$order"
check "claim labels wip and records the session" "1" "$(grep -c 'issues/6/comments -f body=Mandate claim' "$GH_LOG")"
: >"$fix/wip"
printf '%s\n' '[{"id": 150, "body": "Mandate claim\nSession: other"}, {"id": 200, "body": "Mandate claim\nSession: s"}]' >"$fix/comments-5.json"
check "a later claim loses the race and picks again" "#4 next" "$("$root/bin/mandate" next --claim | head -n1)"
check "the losing claim comment is deleted" "1" "$(grep -c 'DELETE repos/o/r/issues/comments/200' "$GH_LOG")"
rm "$fix/comments-5.json"
printf '5\n4\n' >"$fix/wip"
echo '[{"number": 15, "head": {"sha": "aaa"}, "mergeable_state": "clean"}, {"number": 17, "head": {"sha": "bbb"}, "mergeable_state": "dirty"}]' >"$fix/pulls.json"
mine='[{"commit": {"message": "fix\n\nSession: s"}}]'
printf "%s\n" "$mine" >"$fix/commits-15.json"
printf "%s\n" "$mine" >"$fix/commits-17.json"
echo '{"check_runs": [{"name": "ci", "conclusion": "failure"}]}' >"$fix/checks-aaa.json"
check "own red PR after reverse and next" "#15 a PR" "$("$root/bin/mandate" next | head -n1)"
check "own red PR is returned, not claimed" "#15 a PR|0" "$("$root/bin/mandate" next --claim | head -n1)|$(grep -c '^15$' "$fix/wip")"
echo '{"check_runs": [{"name": "mandate-gate", "conclusion": "failure"}]}' >"$fix/checks-aaa.json"
check "a red gate is waiting, not failing; then own unmergeable PR" "#17 stuck PR" "$("$root/bin/mandate" next | head -n1)"
echo '[{"state": "CHANGES_REQUESTED"}]' >"$fix/reviews-15.json"
check "requested changes count as red" "#15 a PR" "$("$root/bin/mandate" next | head -n1)"
rm "$fix/reviews-15.json"
printf '%s\n' '[{"commit": {"message": "x\n\nSession: other"}}]' >"$fix/commits-17.json"
check "another session's PRs are not ours" "#3 handoff" "$("$root/bin/mandate" next | head -n1)"
rm -f "$fix/pulls.json"
old='"updated_at": "2020-01-01T00:00:00Z"'
cat >"$fix/issues.json" <<JSON
[
  {"number": 20, "title": "fresh claim", "labels": [{"name": "wip"}], "updated_at": "2999-01-01T00:00:00Z", $m},
  {"number": 21, "title": "stale but in a PR", "labels": [{"name": "wip"}], $old, $m},
  {"number": 22, "title": "stale claim", "labels": [{"name": "wip"}], $old, $m},
  {"number": 23, "title": "plain", "labels": [], $m}
]
JSON
echo '[{"number": 30, "body": "Closes #21", "head": {"sha": "ccc"}, "mergeable_state": "clean"}]' >"$fix/pulls.json"
echo '[]' >"$fix/commits-30.json"
: >"$fix/wip"
check "a stale claim is workable; fresh or in an open PR is not" "#22 stale claim" "$("$root/bin/mandate" next | head -n1)"
check "a stale claim is claimed afresh" "#22 stale claim|1" "$("$root/bin/mandate" next --claim | head -n1)|$(grep -c 'issues/22/comments -f body=Mandate claim' "$GH_LOG")"
check "claim needs a session" "rc=1" "$(MANDATE_SESSION='' "$root/bin/mandate" next --claim 2>/dev/null; echo "rc=$?")"
unset GITHUB_REPOSITORY FIX MANDATE_SESSION
rm -rf "$fix"

rm -rf "$stub"
exit $((failures > 0))
