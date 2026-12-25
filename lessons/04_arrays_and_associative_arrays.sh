#!/usr/bin/env bash
set -euo pipefail

targets=('git' 'my config' 'waybar')
statuses=(pass warn fail)
declare -A counts=([pass]=0 [warn]=0 [fail]=0)

for i in "${!targets[@]}"; do
  status=${statuses[i]}
  counts[$status]=$((counts[$status] + 1))
  printf '%s: %s\n' "${targets[i]}" "$status"
done
printf '%s passed, %s warnings, %s failed\n' \
  "${counts[pass]}" "${counts[warn]}" "${counts[fail]}"

# Exercise: append a target and a status. Why must both arrays be updated?
