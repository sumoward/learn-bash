#!/usr/bin/env bash
set -euo pipefail

show_args() {
  printf 'argc=%s\n' "$#"
  printf '  <%s>\n' "$@"
}

target='My Config/*.conf'
show_args "$target"
(
  set -f # Isolate word splitting from filename expansion.
  IFS=' '
  # shellcheck disable=SC2086 # Deliberate contrast with the quoted call.
  show_args $target
)

# Exercise: put a tab in target. Which result changes if you also add $'\t' to IFS?
