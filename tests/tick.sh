#!/usr/bin/env bash
# Tests for mandate tick with gh, mandate status, mandate next and the start hook stubbed.
set -uo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
failures=0
stub=$(mktemp -d)
export PATH=$stub:$PATH MANDATE_CONFIG=$stub
unset GITHUB_REPOSITORY

check() { # check name want got
  if [[ $3 == "$2" ]]; then echo "ok   $1"; else echo "FAIL $1: expected [$2], got [$3]"; failures=$((failures + 1)); fi
}

printf '# owners\nzaofang\nanimal-spirits\n' >"$stub/owners"
cat >"$stub/gh" <<'SH'
#!/usr/bin/env bash
case "$*" in
  *user:zaofang*) printf 'zaofang/busy\nzaofang/full\nzaofang/idle\nzaofang/paused\nzaofang/ready\n' ;;
  *user:animal-spirits*) echo animal-spirits/ready ;;
  *contents/.mandate/session.md*) echo 'Your session id is $MANDATE_SESSION.' ;;
  *contents/.mandate/review.md*) echo 'Review as $MANDATE_SESSION.' ;;
esac
SH
cat >"$stub/mandate-status" <<'SH'
#!/usr/bin/env bash
case $1 in
  */paused) printf 'work no: paused\nlive 0/2 sessions\n' ;;
  */busy) printf 'work yes\nlive 2/2 sessions\n' ;;
  */full) printf 'work yes\nlive 0/1 sessions\n' ;;
  */idle) printf 'work yes\nlive 0/2 sessions\n' ;;
  *) printf 'work yes\nlive 1/2 sessions\n' ;;
esac
SH
cat >"$stub/mandate-next" <<'SH'
#!/usr/bin/env bash
if [[ ${1:-} == --review ]]; then
  case $GITHUB_REPOSITORY in */idle | */full) echo "#7 review me" ;; esac
  exit 0
fi
[[ $GITHUB_REPOSITORY == */idle ]] || echo "#1 work"
SH
cat >"$stub/start" <<'SH'
#!/usr/bin/env bash
{ echo "$1 $2 $MANDATE_SESSION"; cat; } >"$MANDATE_CONFIG/started-${1//\//_}"
SH
chmod +x "$stub"/gh "$stub"/mandate-status "$stub"/mandate-next "$stub"/start

out=$("$root/bin/mandate" tick | sed -E 's/ [0-9a-f]{32}$/ ID/')
check "tick starts reviewers first, then work sessions" "start animal-spirits/ready ID
skip zaofang/busy: 2/2 sessions live
review zaofang/full 7 ID
review zaofang/idle 7 ID
skip zaofang/idle: nothing workable
skip zaofang/paused: paused
start zaofang/ready ID" "$out"
check "tick without --start starts nothing" "" "$(compgen -G "$stub/started-*")"
id=$("$root/bin/mandate" tick --start | sed -n 's|^start zaofang/ready ||p')
for _ in 1 2 3 4 5 6 7 8 9 10; do [[ -s $stub/started-zaofang_ready ]] && break; sleep 0.2; done
check "tick --start runs the start hook with the session prompt" "zaofang/ready $id $id
Your session id is $id." "$(cat "$stub/started-zaofang_ready")"

rm -f "$stub"/started-*
"$root/bin/mandate" tick --start >/dev/null
for _ in 1 2 3 4 5 6 7 8 9 10; do [[ -s $stub/started-zaofang_full ]] && break; sleep 0.2; done
check "a reviewer gets the review prompt" "Review as" "$(sed -n 2p "$stub/started-zaofang_full" | cut -d' ' -f1,2)"

mkdir "$stub/apps"
: >"$stub/apps/zaofang.pem"
cat >"$stub/mandate-token" <<'SH'
#!/usr/bin/env bash
echo "tok-$1"
SH
for c in gh mandate-status; do
  mv "$stub/$c" "$stub/$c.base"
  cat >"$stub/$c" <<'SH'
#!/usr/bin/env bash
echo "${0##*/} ${GH_TOKEN:-none} $*" >>"$MANDATE_CONFIG/as"
exec "$0.base" "$@"
SH
done
chmod +x "$stub"/mandate-token "$stub"/gh "$stub"/mandate-status
GH_TOKEN=login "$root/bin/mandate" tick >/dev/null
check "an owner with an App key is searched as its App" "gh tok-zaofang
gh login" "$(sed -n 's/^\(gh [^ ]*\) .*search.*/\1/p' "$stub/as")"
check "and its projects are read as its App" "mandate-status login animal-spirits/ready
mandate-status tok-zaofang zaofang/ready" "$(grep -E '^mandate-status .* [a-z-]+/ready$' "$stub/as")"

rm -rf "$stub"
exit $((failures > 0))
