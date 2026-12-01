#!/usr/bin/env bash
# runner/install.sh: set up this Linux user as a Mandate runner host. Run from a clone of zaofang/mandate.
# Links the CLI into ~/.local/bin, creates ~/.config/mandate (owners, apps/, start hook) and installs
# the systemd user timer without enabling it.
set -euo pipefail

here=$(cd "$(dirname "$0")/.." && pwd)
conf=$HOME/.config/mandate
units=$HOME/.config/systemd/user

missing=
for t in git gh jq yq curl openssl claude systemctl; do command -v "$t" >/dev/null || missing+=" $t"; done
[[ -z $missing ]] || { echo "install: missing:$missing" >&2; exit 1; }

mkdir -p "$HOME/.local/bin" "$conf" "$units"
ln -sf "$here"/bin/mandate* "$HOME/.local/bin/"
ln -sf "$here/bin/mandate-start" "$conf/start"
install -d -m 700 "$conf/apps"
[[ -f $conf/owners ]] || printf '# One GitHub owner per line whose topic:mandate repositories the runner works.\n' >"$conf/owners"
sed "s|@PATH@|$HOME/.local/bin:$PATH|" "$here/runner/mandate-tick.service" >"$units/mandate-tick.service"
cp "$here/runner/mandate-tick.timer" "$units/"
systemctl --user daemon-reload

echo "installed; add owners to $conf/owners and each App's id and key to $conf/apps, then see runner/README.md"
