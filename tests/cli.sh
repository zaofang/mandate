#!/usr/bin/env bash
# Tests for the mandate CLI with gh stubbed. Each command's cases build scratch repositories.
set -uo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
failures=0
stub=$(mktemp -d)
export PATH=$stub:$PATH GH_LOG=$stub/log
unset GITHUB_REPOSITORY

check() { # check name want got
  if [[ $3 == "$2" ]]; then echo "ok   $1"; else echo "FAIL $1: expected [$2], got [$3]"; failures=$((failures + 1)); fi
}

# dispatcher
check "dispatch to a command" "$(cd "$root" && bin/mandate repo)" "$(cd "$root" && bin/mandate-repo)"
bin_out=$("$root/bin/mandate" no-such-command 2>&1; echo "rc=$?")
check "unknown command fails" $'mandate: unknown command: no-such-command\nrc=1' "$bin_out"
check "repo from an ssh remote" "o/r" "$(d=$(mktemp -d); git -C "$d" init -q; git -C "$d" remote add origin git@github.com:o/r.git; cd "$d" && "$root/bin/mandate-repo")"

# tier: an origin with a PR ref, gh answering for PR 1
origin=$(mktemp -d)
work=$(mktemp -d)
cp -R "$root/template/." "$work"
git -C "$work" init -q -b main
git -C "$work" add -A && git -C "$work" -c user.name=t -c user.email=t@t commit -qm base
git init -q --bare "$origin" && git -C "$work" remote add origin "$origin" && git -C "$work" push -q origin main 2>/dev/null
git -C "$work" checkout -q -b feature
echo x >>"$work/VISION.md"
git -C "$work" -c user.name=t -c user.email=t@t commit -qam change
git -C "$work" push -q origin feature:refs/pull/1/head 2>/dev/null
head=$(git -C "$work" rev-parse HEAD)
cat >"$stub/gh" <<SH
#!/usr/bin/env bash
case "\$*" in
  *"pulls/1 --jq"*'base.ref'*) echo "main $head" ;;
  *"pulls?state=open&head=o:feature"*) echo 1 ;;
esac
exit 0
SH
chmod +x "$stub/gh"
git -C "$work" remote set-url origin "$origin"
export GITHUB_REPOSITORY=o/r
check "tier of a PR" "Gate" "$(cd "$work" && "$root/bin/mandate" tier 1 2>/dev/null | head -n1)"
check "tier of the current branch" "Gate" "$(cd "$work" && "$root/bin/mandate" tier 2>/dev/null | head -n1)"
check "tier leaves no worktree" "1" "$(git -C "$work" worktree list | wc -l | tr -d ' ')"
unset GITHUB_REPOSITORY
rm -rf "$origin" "$work"

rm -rf "$stub"
exit $((failures > 0))
