#!/usr/bin/env bash
# Tests for mandate next --review with gh serving fixtures through jq.
set -uo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
failures=0
stub=$(mktemp -d)
fix=$(mktemp -d)
export PATH=$stub:$PATH FIX=$fix GITHUB_REPOSITORY=o/r

check() { # check name want got
  if [[ $3 == "$2" ]]; then echo "ok   $1"; else echo "FAIL $1: expected [$2], got [$3]"; failures=$((failures + 1)); fi
}

cat >"$stub/gh" <<'SH'
#!/usr/bin/env bash
jqx=. method=GET path=
while (($#)); do
  case $1 in api) ;; -X) method=$2; shift ;; --jq) jqx=$2; shift ;; -f | -H) shift ;; *) path=$1 ;; esac
  shift
done
case "$method $path" in
  "GET repos/o/r/pulls?state=open&sort=created"*) f=$(cat "$FIX/pulls.json") ;;
  GET\ repos/o/r/pulls/*/commits*) n=${path#repos/o/r/pulls/}; f=$(cat "$FIX/commits-${n%%/*}.json" 2>/dev/null || echo '[]') ;;
  GET\ repos/o/r/issues/*/comments*page=1) n=${path#repos/o/r/issues/}; f=$(cat "$FIX/comments-${n%%/*}.json" 2>/dev/null || echo '[]') ;;
  GET\ repos/o/r/issues/*/comments*since=*) n=${path#repos/o/r/issues/}; f=$(cat "$FIX/claims-${n%%/*}.json") ;;
  GET\ repos/o/r/issues/*/comments*) f='[]' ;;
  POST\ repos/o/r/issues/*/comments) n=${path#repos/o/r/issues/}; echo "${n%%/*}" >>"$FIX/posted"; f='{"id": 200, "created_at": "2026-11-30T12:00:10Z"}' ;;
  DELETE\ *) echo "$path" >>"$FIX/deleted"; f='{}' ;;
  GET\ repos/o/r/issues/*) n=${path#repos/o/r/issues/}; f=$(jq ".[] | select(.number == $n)" "$FIX/pulls.json") ;;
  *) f='[]' ;;
esac
jq -r "$jqx" <<<"$f"
SH
chmod +x "$stub/gh"

ago() { jq -rn --argjson s "$1" 'now - $s | todate'; }
pulls() { # pulls <number:labels>...: open PRs in creation order, head abc<number>def0123, by app[bot]
  local p n l out=()
  for p; do
    n=${p%%:*} l=${p#*:}
    out+=("$(jq -n --argjson n "$n" --arg l "$l" '{number: $n, title: "pr \($n)", body: "", draft: false, head: {sha: "abc\($n)def0123"},
      user: {login: "app[bot]"}, labels: [$l | splits(",") | select(. != "") | {name: .}]}')")
  done
  printf '%s\n' "${out[@]}" | jq -s . >"$fix/pulls.json"
}
comment() { # comment <pr> <user> <seconds ago> <body>: append a comment
  local f=$fix/comments-$1.json
  [[ -f $f ]] || echo '[]' >"$f"
  jq --arg u "$2" --arg at "$(ago "$3")" --arg b "$4" '. + [{user: {login: $u}, created_at: $at, body: $b}]' "$f" >"$f.t" && mv "$f.t" "$f"
}
verdict() { printf 'Mandate review\nHead: %s\nSession: r1\nVerdict: %s\n' "$1" "$2"; }
reset() { rm -f "$fix"/*; unset MANDATE_SESSION; }
next() { "$root/bin/mandate" next --review "$@" | sed -n 1p; }

reset; pulls 3:review 4:review; check "oldest PR labeled review" "#3 pr 3" "$(next)"
reset; pulls 3: 4:gate; check "no review label, nothing to review" "" "$(next)"
reset; pulls 3:review; jq '.[0].draft = true' "$fix/pulls.json" >"$fix/p" && mv "$fix/p" "$fix/pulls.json"; check "drafts wait" "" "$(next)"
reset; pulls 3:review 4:review; comment 3 'app[bot]' 60 "$(verdict abc3def0 approve)"; check "a verdict on the head is done" "#4 pr 4" "$(next)"
reset; pulls 3:review; comment 3 'app[bot]' 60 "$(verdict abc3def0 changes)"; check "changes is a verdict too" "" "$(next)"
reset; pulls 3:review; comment 3 'app[bot]' 60 "$(verdict oldhead1 approve)"; check "a verdict on an older head does not count" "#3 pr 3" "$(next)"
reset; pulls 3:review; comment 3 someone 60 "$(verdict abc3def0 approve)"; check "only the PR author's account gives verdicts" "#3 pr 3" "$(next)"
reset; pulls 3:review; comment 3 'app[bot]' 600 $'Mandate claim\nSession: r2'; check "a live reviewer holds the PR" "" "$(next)"
reset; pulls 3:review; comment 3 'app[bot]' 10800 $'Mandate claim\nSession: r2'; check "a reviewer claim past the timeout is dead" "#3 pr 3" "$(next)"
reset; pulls 3:review; comment 3 'app[bot]' 900 $'Mandate claim\nSession: r2'; comment 3 'app[bot]' 600 "$(verdict oldhead1 changes)"
check "a claim before the last verdict is over" "#3 pr 3" "$(next)"
reset; pulls 3:review 4:review; printf '%s\n' '[{"commit": {"message": "fix\n\nSession: s"}}]' >"$fix/commits-3.json"
check "a session never reviews its own PR" "#4 pr 4" "$(MANDATE_SESSION=s next)"

reset; pulls 3:review; printf '%s\n' '[{"id": 200, "body": "Mandate claim\nSession: s"}]' >"$fix/claims-3.json"
check "--claim takes the PR" "#3 pr 3" "$(MANDATE_SESSION=s next --claim)"
check "--claim comments on the PR" "3" "$(cat "$fix/posted")"
reset; pulls 3:review; printf '%s\n' '[{"id": 150, "body": "Mandate claim\nSession: x"}, {"id": 200, "body": "Mandate claim\nSession: s"}]' >"$fix/claims-3.json"
check "a rival claim made together wins" "" "$(MANDATE_SESSION=s next --claim)"
check "the losing claim is deleted" "repos/o/r/issues/comments/200" "$(cat "$fix/deleted")"

rm -rf "$stub" "$fix"
exit $((failures > 0))
