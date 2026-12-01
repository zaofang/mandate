#!/usr/bin/env bash
# Tests for mandate status with gh stubbed.
set -uo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
failures=0
stub=$(mktemp -d)
export PATH=$stub:$PATH GH_LOG=$stub/log
unset GITHUB_REPOSITORY

check() { # check name want got
  if [[ $3 == "$2" ]]; then echo "ok   $1"; else echo "FAIL $1: expected [$2], got [$3]"; failures=$((failures + 1)); fi
}

# status: gh answering from STATUS, PAUSED, BUDGET and SESSIONS
cat >"$stub/gh" <<'SH'
#!/usr/bin/env bash
case "$*" in
  *contents/VISION.md*) printf -- '---\nname: p\nstatus: %s\n---\n# P\nstatus: ignored\n' "$STATUS" ;;
  *contents/.mandate/policy.yml*) printf 'bdfl: b\nbudget:\n  sessions_per_day: %s\n  concurrency: 2\n' "$BUDGET" ;;
  *"issues/comments?"*"&page=1 "*) printf '%s\n' $SESSIONS ;;
  *"labels=control,paused"*) echo "$PAUSED" ;;
  *milestones*) echo "milestone 004 Runner: 2/8 issues closed" ;;
  *review-requested:b*) echo "ask #82 Gate change" ;;
  *assignee:b*) printf 'ask #82 Gate change\nask #9 Pick a name\n' ;;
  *labels=blocked*"&page=1 "*) echo "blocked #5 Flaky host" ;;
  *"labels=job&state=open&per_page=100&page=1 "*) [[ -n ${JOBS:-} ]] && printf '30 Calibrate\n31 Bench\n' ;;
  *"issues/30/comments?&per_page=100&page=1 "*) printf '2026-01-01T00:00:00Z\n' ;;
  *"issues/31/comments?&per_page=100&page=1 "*) printf '2999-01-01T00:00:00Z\n' ;;
  *"pulls?state=open&per_page=100&page=1 "*) [[ -n ${BDFL_PRS:-} ]] && printf '7 Agent fix\n8 Own edit\n' ;;
  *pulls/7/commits*) printf 'fix: x\n\nSession: s1\n' ;;
  *pulls/8/commits*) echo 'docs: typo' ;;
esac
exit 0
SH
chmod +x "$stub/gh"
status() { STATUS=$1 PAUSED=$2 BUDGET=$3 SESSIONS=$4 "$root/bin/mandate" status o/r; }
check "status of a working project" "repo o/r
status active
work yes
budget 10/12 sessions left today
live 2/2 sessions
milestone 004 Runner: 2/8 issues closed
ask #82 Gate change
ask #9 Pick a name
blocked #5 Flaky host" "$(status active 0 12 's1 s1 s2')"
check "paused project may not work" "work no: paused" "$(status active 1 12 '' | grep ^work)"
check "archived project may not work" "work no: archived" "$(status archived 0 12 '' | grep ^work)"
check "out of budget" $'work no: out of budget\nbudget 0/2 sessions left today' "$(status maintenance 0 2 's1 s2' | grep -E '^(work|budget)')"
check "every reason listed" "work no: inception, paused, out of budget" "$(status inception 1 1 s1 | grep ^work)"
check "job past its deadline is stalled" "job-stalled #30 Calibrate" "$(JOBS=1 status active 0 12 '' | grep ^job-stalled)"
check "agent PR opened as the BDFL" "bdfl-pr #7 Agent fix" "$(BDFL_PRS=1 status active 0 12 '' | grep ^bdfl-pr)"
check "no agent PR opened as the BDFL" "" "$(status active 0 12 '' | grep ^bdfl-pr)"

rm -rf "$stub"
exit $((failures > 0))
