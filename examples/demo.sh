#!/usr/bin/env bash
# Demo: audit a half-finished Omarchy install (fixture, not your machine).
# Builds a fake $HOME with Hyprland config but no Waybar, stubs the
# commands that "exist", and shows the report, JSON summary and the
# generated fix script. Safe anywhere: everything is in a temp dir.
set -euo pipefail

here=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

mkdir -p "$tmp/home/.config/hypr" "$tmp/bin"
touch "$tmp/home/.config/hypr/hyprland.conf"
for c in git nvim tmux rg curl ssh hyprctl; do
  printf '#!/bin/sh\nexit 0\n' >"$tmp/bin/$c"
  chmod +x "$tmp/bin/$c"
done
printf '#!/bin/sh\necho enabled\n' >"$tmp/bin/systemctl"
chmod +x "$tmp/bin/systemctl"

export HOME="$tmp/home"
export PATH="$tmp/bin:/usr/bin:/bin"
export OMARCHY_CHECK_SYSTEMCTL="$tmp/bin/systemctl"
unset EDITOR || true

echo '$ omarchy-check --root <fixture-home>   # waybar etc. not installed yet'
"$here/bin/omarchy-check" --root "$tmp/home" | sed "s|$tmp|<fixture>|g" || echo "(exit $?: a required check failed, as expected)"
echo
echo '$ omarchy-check --root <fixture-home> --fix-script'
"$here/bin/omarchy-check" --root "$tmp/home" --fix-script | sed "s|$tmp|<fixture>|g" || true
