#!/usr/bin/env bash
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

fixture="$tmp/my config"
printf '%s\n' 'temporary contents' >"$fixture"
[[ -f $fixture ]]
printf 'created %s; EXIT will remove its parent\n' "$fixture"

# Exercise: add exit 1 after printing the fixture path. Does the directory still exist?
