#!/usr/bin/env bash
set -euo pipefail

require_item() {
  (($# == 1)) || return 2
  [[ $1 == ready ]]
}

for item in ready missing; do
  if require_item "$item"; then
    printf '%s: pass (0)\n' "$item"
  else
    printf '%s: fail (%s)\n' "$item" "$?"
  fi
done

if require_item; then
  exit 1
else
  status=$?
  [[ $status == 2 ]]
  printf 'no argument: usage error (%s)\n' "$status"
fi

# Exercise: add a third item above. Why does a failure in the if not stop the loop?
