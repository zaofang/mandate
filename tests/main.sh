#!/usr/bin/env bash
# Tests for mandate-main: one `bug` issue per red default branch, closed when it is green again.
set -uo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
failures=0
stub=$(mktemp -d)
export PATH=$stub:$PATH LOG=$stub/log OPEN=$stub/open
export GITHUB_REPOSITORY=o/r BRANCH=main HEAD_SHA=abc123 RUN_URL=https://github.com/o/r/actions/runs/9

cat >"$stub/gh" <<'SH'
#!/usr/bin/env bash
echo "$*" >>"$LOG"
case $* in
  *"issues?labels=bug&state=open"*) cat "$OPEN" 2>/dev/null || true ;;
  "api repos/o/r/issues -f"*) echo 42 ;;
esac
SH
chmod +x "$stub/gh"

expect() { # expect <pattern|!pattern> <name>: grep the gh log
  local p=$1 hit=1
  if [[ $p == !* ]]; then grep -qE -- "${p#!}" "$LOG" && hit=0; else grep -qE -- "$p" "$LOG" || hit=0; fi
  if ((hit)); then echo "ok   $2"; else echo "FAIL $2"; sed 's/^/     /' "$LOG"; failures=$((failures + 1)); fi
}
run() { rm -f "$LOG"; touch "$LOG"; CONCLUSION=$1 "$root/bin/mandate-main" >/dev/null; }

rm -f "$OPEN"; run failure
expect 'api repos/o/r/issues -f title=main is red -f body=.ci. failed on .main. at abc123: https://github.com/o/r/actions/runs/9' "red main opens a bug naming the commit"
expect 'labels\[\]=bug' "the issue is labeled bug"

echo 42 >"$OPEN"; run failure
expect 'api repos/o/r/issues/42/comments -f body=.ci. failed on .main. at abc123' "red again comments on the open bug"
expect '!-f title=' "red again opens no second bug"

echo 42 >"$OPEN"; run success
expect 'api repos/o/r/issues/42/comments -f body=Green again at abc123' "green comments on the bug"
expect 'PATCH repos/o/r/issues/42 -f state=closed' "green closes the bug"

rm -f "$OPEN"; run success
expect '!issues/[0-9]+' "green with no bug touches nothing"

rm -f "$OPEN"; run cancelled
expect '!-f ' "a cancelled run writes nothing"

rm -rf "$stub"
exit $((failures > 0))
