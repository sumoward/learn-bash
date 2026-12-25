#!/usr/bin/env bash
set -euo pipefail

# shellcheck disable=SC2088 # The manifest contains a literal tilde.
target='~/.config/hypr/hyprland.conf'
relative=${target#'~/'}
basename=${relative##*/}
printf 'relative=%s basename=%s stem=%s\n' "$relative" "$basename" "${basename%.conf}"

editor=''
printf 'default if unset or empty: %s\n' "${editor:-nvim}"
printf 'default only if unset: <%s>\n' "${editor-nvim}"
unset editor
[[ ${editor-nvim} == nvim ]]

# Exercise: change the target to a file ending in .toml. What does the %.conf do now?
