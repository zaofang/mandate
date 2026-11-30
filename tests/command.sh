#!/usr/bin/env bash
# Tests for bin/mandate-command with gh stubbed. The stub logs every call; ITEM is the issue JSON it returns.
set -uo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
failures=0
stub=$(mktemp -d)
cat >"$stub/gh" <<'SH'
#!/usr/bin/env bash
echo "$*" >>"$LOG"
case "$*" in
  "api repos/o/r/issues/5") echo "$ITEM" ;;
  "api repos/o/r/pulls/5 --jq .merged") echo "${MERGED:-false}" ;;
  "api repos/o/r/issues -f"*) echo 9 ;;
esac
exit 0
SH
chmod +x "$stub/gh"
work=$(mktemp -d)
mkdir -p "$work/.mandate" && cp "$root/.mandate/policy.yml" "$work/.mandate/"
export PATH=$stub:$PATH GITHUB_REPOSITORY=o/r ISSUE=5 LOG=$work/log

issue='{"title":"T","state":"open","labels":[]}'
control='{"title":"Control","state":"open","labels":[{"name":"control"}]}'
pr='{"title":"T","state":"closed","labels":[],"pull_request":{}}'

expect() { # expect <grep pattern|!pattern> name; runs with AUTHOR, COMMENT_BODY, ITEM set by the caller
  local want=$1 name=$2 ok
  : >"$LOG"
  (cd "$work" && bash "$root/bin/mandate-command" >/dev/null 2>&1)
  if [[ $want == !* ]]; then ! grep -q -- "${want#!}" "$LOG" && ok=1 || ok=0; else grep -q -- "$want" "$LOG" && ok=1 || ok=0; fi
  if ((ok)); then echo "ok   $name"; else echo "FAIL $name"; sed 's/^/     /' "$LOG"; failures=$((failures + 1)); fi
}

AUTHOR=someone COMMENT_BODY=/pause ITEM=$control expect '!labels' "non-BDFL ignored"
AUTHOR=amteb COMMENT_BODY=/pause ITEM=$control expect 'labels\[\]=paused' "/pause on control issue"
AUTHOR=amteb COMMENT_BODY=/pause ITEM=$issue expect '!labels\[\]=paused' "/pause elsewhere refused"
AUTHOR=amteb COMMENT_BODY=/resume ITEM=$control expect 'DELETE repos/o/r/issues/5/labels/paused' "/resume"
AUTHOR=amteb COMMENT_BODY='/reverse wrong call' ITEM=$pr MERGED=true expect 'labels\[\]=reverse' "/reverse on merged PR"
AUTHOR=amteb COMMENT_BODY=/reverse ITEM=$pr MERGED=false expect '!labels\[\]=reverse' "/reverse on unmerged PR refused"
AUTHOR=amteb COMMENT_BODY=/drop ITEM=$issue expect 'state_reason=not_planned' "/drop issue"
AUTHOR=amteb COMMENT_BODY=$'/next Add a status page\nDetails.' ITEM=$control expect 'title=Add a status page' "/next"
AUTHOR=amteb COMMENT_BODY='/pick 2' ITEM='{"title":"T","state":"open","labels":[],"pull_request":{}}' expect 'Option 2 picked' "/pick"
AUTHOR=amteb COMMENT_BODY='looks good /pause' ITEM=$control expect '!labels\[\]=paused' "command only at start"

rm -rf "$stub" "$work"
exit $((failures > 0))
