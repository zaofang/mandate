#!/usr/bin/env bash
# Tests for mandate new and mandate number on scratch repositories.
set -uo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
failures=0
stub=$(mktemp -d)
export PATH=$stub:$PATH GH_LOG=$stub/log
unset GITHUB_REPOSITORY

check() { # check name want got
  if [[ $3 == "$2" ]]; then echo "ok   $1"; else echo "FAIL $1: expected [$2], got [$3]"; failures=$((failures + 1)); fi
}

# new and number: two branches each add an ADR; the second merges main and renumbers
repo=$(mktemp -d)
git -C "$repo" init -q -b main
mkdir -p "$repo/.mandate" "$repo/docs/adr"
cp -R "$root/template/.mandate/templates" "$repo/.mandate/"
echo x >"$repo/docs/adr/0001-first.md"
git -C "$repo" add -A && git -C "$repo" -c user.name=t -c user.email=t@t commit -qm base
g() { git -C "$repo" -c user.name=t -c user.email=t@t "$@"; }
check "new adr" "docs/adr/NNNN-use-sqlite.md" "$(cd "$repo" && "$root/bin/mandate" new adr 'Use SQLite!')"
check "new adr branches from main" "claude/adr-use-sqlite" "$(g branch --show-current)"
check "new adr fills the title" "title: Use SQLite!" "$(grep '^title:' "$repo/docs/adr/NNNN-use-sqlite.md")"
echo 'See [ADR](docs/adr/NNNN-use-sqlite.md).' >"$repo/README.md"
g add -A && g commit -qm a
g checkout -q main
(cd "$repo" && "$root/bin/mandate" new adr 'Use Postgres' >/dev/null)
g add -A && g commit -qm b
g checkout -q claude/adr-use-sqlite
check "number the first branch" "docs/adr/0002-use-sqlite.md" "$(cd "$repo" && "$root/bin/mandate" number)"
check "number fixes the id" "id: 0002" "$(grep '^id:' "$repo/docs/adr/0002-use-sqlite.md")"
check "number fixes references" "See [ADR](docs/adr/0002-use-sqlite.md)." "$(cat "$repo/README.md")"
g commit -qam number && g checkout -q main && g merge -q --ff-only claude/adr-use-sqlite
g checkout -q claude/adr-use-postgres && g merge -q --no-edit main
check "number after merging main" "docs/adr/0003-use-postgres.md" "$(cd "$repo" && "$root/bin/mandate" number)"
check "numbers are contiguous" "0001-first.md 0002-use-sqlite.md 0003-use-postgres.md" "$(cd "$repo/docs/adr" && echo *)"
check "new milestone" "docs/milestones/NNN-runner.md" "$(cd "$repo" && "$root/bin/mandate" new milestone Runner)"
check "milestone numbers from 001" "docs/milestones/001-runner.md" "$(cd "$repo" && "$root/bin/mandate" number)"
check "new needs a kind" "rc=1" "$(cd "$repo" && "$root/bin/mandate" new rfc x 2>/dev/null; echo "rc=$?")"
rm -rf "$repo"

rm -rf "$stub"
exit $((failures > 0))
