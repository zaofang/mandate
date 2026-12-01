#!/usr/bin/env bash
# Tests for mandate job with gh stubbed.
set -uo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
failures=0
stub=$(mktemp -d)
export PATH=$stub:$PATH GH_LOG=$stub/log GITHUB_REPOSITORY=o/r MANDATE_LOG_DIR=$stub/logs

check() { # check name want got
  if [[ $3 == "$2" ]]; then echo "ok   $1"; else echo "FAIL $1: expected [$2], got [$3]"; failures=$((failures + 1)); fi
}

cat >"$stub/gh" <<'SH2'
#!/usr/bin/env bash
printf '%s\n' "$*" >>"$GH_LOG"
exit 0
SH2
chmod +x "$stub/gh"

# Comment bodies posted, one per entry, with the log path and deadline normalised.
bodies() { awk '/^api /{on = sub(/^api -X POST repos\/o\/r\/issues\/5\/comments -f body=/, "")} on' "$GH_LOG" |
  sed -E 's#^Log: .*#Log: LOG#; s/^Deadline: .*/Deadline: D/; s/^Host: .*/Host: H/'; }

: >"$GH_LOG"
log=$("$root/bin/mandate" job 5 --limit 2h -- sh -c 'echo working')
check "job exits with its command's status" "0" "$?"
check "job output goes to the log" "working" "$(cat "$log")"
check "job labels, comments start and finish, releases" "api -X POST repos/o/r/issues/5/labels -f labels[]=job
api -X DELETE repos/o/r/issues/5/labels/job
api -X DELETE repos/o/r/issues/5/labels/wip" "$(grep -E '/labels' "$GH_LOG")"
check "job start and done comments" "Mandate job started
Command: sh -c echo working
Host: H
Log: LOG
Deadline: D
Mandate job done
Exit: 0
Log: LOG" "$(bodies)"
deadline=$(sed -n 's/^Deadline: //p' "$GH_LOG")
check "deadline is the limit from now" "1" "$(jq -n --arg d "$deadline" '($d | fromdate) - now | . > 7100 and . < 7300 | if . then 1 else 0 end')"

: >"$GH_LOG"
"$root/bin/mandate" job '#5' -- sh -c 'exit 3' >/dev/null
check "failed job keeps the exit code" "3" "$?"
check "failed job comments failed" "Mandate job failed
Exit: 3" "$(bodies | sed -n '/^Mandate job failed/,+1p')"
check "failed job still releases" "2" "$(grep -c 'labels/\(job\|wip\)$' "$GH_LOG")"

: >"$GH_LOG"
"$root/bin/mandate" job 5 -- sleep 30 >/dev/null &
for _ in $(seq 50); do grep -q 'Mandate job started' "$GH_LOG" && break; sleep 0.1; done
kill -TERM $!
wait $!
check "killed job reports failed" "Mandate job failed
Exit: 143" "$(bodies | sed -n '/^Mandate job failed/,+1p')"

check "job needs a command" "rc=1" "$("$root/bin/mandate" job 5 --limit 2h 2>/dev/null; echo "rc=$?")"
check "job rejects a bad limit" "rc=1" "$("$root/bin/mandate" job 5 --limit 2d -- true 2>/dev/null; echo "rc=$?")"

rm -rf "$stub"
exit $((failures > 0))
