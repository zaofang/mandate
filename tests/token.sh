#!/usr/bin/env bash
# Tests for mandate token with the GitHub API stubbed through curl.
set -uo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
failures=0
stub=$(mktemp -d)
export PATH=$stub:$PATH MANDATE_CONFIG=$stub

check() { # check name want got
  if [[ $3 == "$2" ]]; then echo "ok   $1"; else echo "FAIL $1: expected [$2], got [$3]"; failures=$((failures + 1)); fi
}

mkdir "$stub/apps"
openssl genrsa -out "$stub/apps/zaofang.pem" 2048 2>/dev/null
openssl rsa -in "$stub/apps/zaofang.pem" -pubout -out "$stub/pub.pem" 2>/dev/null
echo 12345 >"$stub/apps/zaofang.id"
cat >"$stub/curl" <<'SH'
#!/usr/bin/env bash
echo "$*" >>"$MANDATE_CONFIG/calls"
for a; do [[ $a == 'Authorization: Bearer '* ]] && echo "${a#Authorization: Bearer }" >"$MANDATE_CONFIG/jwt"; done
case "$*" in
  *app/installations\?*) echo '[{"id": 7, "app_slug": "other", "account": {"login": "someone"}}, {"id": 9, "app_slug": "zaofang-mandate", "account": {"login": "Zaofang"}}]' ;;
  *installations/9/access_tokens*) echo "{\"token\": \"ghs_$(wc -l <"$MANDATE_CONFIG/calls")\", \"expires_at\": \"$(date -u -d '+1 hour' +%FT%TZ)\"}" ;;
  *) exit 22 ;;
esac
SH
chmod +x "$stub/curl"

check "token for the owner's installation" "ghs_2" "$("$root/bin/mandate" token zaofang)"
IFS=. read -r h b s <"$stub/jwt"
unb64() { local x=${1//-/+}; x=${x//_//}; while ((${#x} % 4)); do x+='='; done; openssl base64 -d -A <<<"$x"; }
check "JWT names the App id" "12345" "$(unb64 "$b" | jq -r .iss)"
check "JWT is signed with the App key" "Verified OK" "$(printf '%s.%s' "$h" "$b" | openssl dgst -sha256 -verify "$stub/pub.pem" -signature <(unb64 "$s"))"
check "a fresh token is reused" "ghs_2|2" "$("$root/bin/mandate" token zaofang)|$(wc -l <"$stub/calls")"
check "slug" "zaofang-mandate" "$("$root/bin/mandate" token zaofang slug)"
check "git credential helper" "username=x-access-token
password=ghs_2" "$("$root/bin/mandate" token zaofang get)"
check "the cache is private" "600" "$(stat -c %a "$stub/apps/.zaofang.token")"
echo "$(($(date +%s) + 300)) ghs_old zaofang-mandate" >"$stub/apps/.zaofang.token"
check "a token near expiry is replaced" "ghs_4" "$("$root/bin/mandate" token zaofang)"
check "no key, no token" "1" "$("$root/bin/mandate" token animal-spirits 2>/dev/null; echo $?)"
cp "$stub/apps/zaofang.pem" "$stub/apps/elsewhere.pem"
cp "$stub/apps/zaofang.id" "$stub/apps/elsewhere.id"
check "an owner without the App installed" "the App is not installed on elsewhere" "$("$root/bin/mandate" token elsewhere 2>&1 | sed 's/^mandate token: //')"

rm -rf "$stub"
exit $((failures > 0))
