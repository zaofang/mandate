#!/usr/bin/env bash
# Tests for mandate block with gh stubbed.
set -uo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
failures=0
stub=$(mktemp -d)
export PATH=$stub:$PATH GH_LOG=$stub/log
unset GITHUB_REPOSITORY

check() { # check name want got
  if [[ $3 == "$2" ]]; then echo "ok   $1"; else echo "FAIL $1: expected [$2], got [$3]"; failures=$((failures + 1)); fi
}

# block: gh records its calls
cat >"$stub/gh" <<'SH'
#!/usr/bin/env bash
printf '%s\n' "$*" >>"$GH_LOG"
exit 0
SH
chmod +x "$stub/gh"
export GITHUB_REPOSITORY=o/r
: >"$GH_LOG"
check "block an issue" "#7 blocked" "$("$root/bin/mandate" block 7 'two failed fixes')"
check "block labels, comments, releases" "api -X POST repos/o/r/issues/7/labels -f labels[]=blocked
api -X POST repos/o/r/issues/7/comments -f body=blocked: two failed fixes
api -X DELETE repos/o/r/issues/7/labels/wip" "$(cat "$GH_LOG")"
check "block --env" "#8 needs-env" "$("$root/bin/mandate" block --env '#8' 'no GPU host')"
check "block needs a reason" "rc=1" "$("$root/bin/mandate" block 7 2>/dev/null; echo "rc=$?")"
unset GITHUB_REPOSITORY

rm -rf "$stub"
exit $((failures > 0))
