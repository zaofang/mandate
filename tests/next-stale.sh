#!/usr/bin/env bash
# Tests for stale claims in mandate next, with gh stubbed.
set -uo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
failures=0
stub=$(mktemp -d) fix=$(mktemp -d)
export PATH=$stub:$PATH GH_LOG=$stub/log GITHUB_REPOSITORY=o/r FIX=$fix MANDATE_SESSION=s

check() { # check name want got
  if [[ $3 == "$2" ]]; then echo "ok   $1"; else echo "FAIL $1: expected [$2], got [$3]"; failures=$((failures + 1)); fi
}

cat >"$stub/gh" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$*" >>"$GH_LOG"
jqx=. method=GET path=
while (($#)); do
  case $1 in api) ;; -X) method=$2; shift ;; --jq) jqx=$2; shift ;; -f | -H) shift ;; *) path=$1 ;; esac
  shift
done
case "$method $path" in
  "GET repos/o/r/issues?state=open&per_page=100&page=1") f=$(cat "$FIX/issues.json") ;;
  "GET repos/o/r/issues?"*) f='[]' ;;
  POST\ repos/o/r/issues/*/comments) f='{"id": 200, "created_at": "2026-11-30T12:00:10Z"}' ;;
  GET\ repos/o/r/issues/*/comments*) f='[{"id": 200, "body": "Mandate claim\nSession: s"}]' ;;
  GET\ repos/o/r/issues/*) n=${path#repos/o/r/issues/}; f=$(jq ".[] | select(.number == $n)" "$FIX/issues.json") ;;
  "GET repos/o/r/pulls?state=open&per_page=100") f='[{"number": 30, "body": "Closes #21", "head": {"sha": "ccc"}}]' ;;
  GET\ repos/o/r/pulls/*/commits*) f='[]' ;;
  *) f='{}' ;;
esac
jq -r "$jqx" <<<"$f"
EOF
chmod +x "$stub/gh"

m='"milestone": {"title": "004"}' old='"updated_at": "2020-01-01T00:00:00Z"'
cat >"$fix/issues.json" <<JSON
[
  {"number": 20, "title": "fresh claim", "labels": [{"name": "wip"}], "updated_at": "2999-01-01T00:00:00Z", $m},
  {"number": 21, "title": "stale but in a PR", "labels": [{"name": "wip"}], $old, $m},
  {"number": 22, "title": "stale claim", "labels": [{"name": "wip"}], $old, $m},
  {"number": 23, "title": "claim without a date", "labels": [{"name": "wip"}], $m},
  {"number": 24, "title": "plain", "labels": [], $m}
]
JSON
check "a stale claim is workable; fresh, undated or in an open PR is not" "#22 stale claim" "$("$root/bin/mandate" next | head -n1)"
check "a stale claim is claimed afresh" "#22 stale claim|1" \
  "$("$root/bin/mandate" next --claim | head -n1)|$(grep -c 'issues/22/comments -f body=Mandate claim' "$GH_LOG")"

rm -rf "$stub" "$fix"
exit $((failures > 0))
