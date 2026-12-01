#!/usr/bin/env bash
# Tests for mandate start with mandate token, gh, git and claude stubbed.
set -uo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
failures=0
stub=$(mktemp -d)
export PATH=$stub:$PATH MANDATE_WORK=$stub/work MANDATE_CLAUDE=$stub/claude GH_TOKEN=stale

check() { # check name want got
  if [[ $3 == "$2" ]]; then echo "ok   $1"; else echo "FAIL $1: expected [$2], got [$3]"; failures=$((failures + 1)); fi
}

cat >"$stub/mandate-token" <<'SH'
#!/usr/bin/env bash
case ${2:-} in slug) echo zaofang-mandate ;; get) printf 'username=x-access-token\npassword=tok-%s\n' "$1" ;; *) echo "tok-$1" ;; esac
SH
cat >"$stub/gh" <<'SH'
#!/usr/bin/env bash
echo "gh $GH_TOKEN $*" >>"$MANDATE_WORK/../calls"
[[ $* == *'users/zaofang-mandate%5Bbot%5D'* ]] && echo 4242
exit 0
SH
cat >"$stub/git" <<'SH'
#!/usr/bin/env bash
echo "git $*" >>"$MANDATE_WORK/../calls"
if [[ $* == *' clone '* ]]; then
  mkdir -p "${*: -1}/.mandate"
  printf 'budget:\n  sessions_per_day: 12\n  turns_per_session: 150\n' >"${*: -1}/.mandate/policy.yml"
fi
exit 0
SH
cat >"$stub/claude" <<'SH'
#!/usr/bin/env bash
{ echo "claude $* | $MANDATE_SESSION | ${GH_TOKEN:-unset} | $(pwd)"; cat; gh api user; } >>"$MANDATE_WORK/../calls"
exit 3
SH
chmod +x "$stub"/mandate-token "$stub"/gh "$stub"/git "$stub"/claude

out=$(echo 'Session s1 prompt.' | "$root/bin/mandate" start zaofang/ready s1)
code=$?
calls=$(sed "s|$stub|STUB|g" "$stub/calls")
check "clones as the App, ignoring other credential helpers" \
  "git -c credential.helper= -c credential.helper=!$root/bin/mandate token zaofang clone -q https://github.com/zaofang/ready STUB/work/s1/repo" \
  "$(grep ' clone ' <<<"$calls")"
check "commits as the App's bot" "git config user.name zaofang-mandate[bot]
git config user.email 4242+zaofang-mandate[bot]@users.noreply.github.com" "$(grep 'config user' <<<"$calls")"
check "claude runs unattended in the clone with the policy's turns" \
  "claude -p --dangerously-skip-permissions --max-turns 150 | s1 | unset | STUB/work/s1/repo
Session s1 prompt." "$(grep -A1 '^claude' <<<"$calls")"
check "gh in the session gets a fresh App token" "gh tok-zaofang api user" "$(tail -n1 <<<"$calls")"
check "prints start and end and exits with claude's code" "start zaofang/ready s1
end exit 3|3" "$(sed -E 's/ [0-9T:Z-]+ / /' <<<"$out")|$code"
check "the work directory is removed" "" "$(ls "$stub/work")"

rm -rf "$stub"
exit $((failures > 0))
