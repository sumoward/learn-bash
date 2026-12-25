#!/usr/bin/env bash

summarize() {
  local result="audit: $1"
  printf '%s\n' "$result"
}

main() {
  set -euo pipefail
  local result='caller data'
  summarize pass
  [[ $result == 'caller data' ]]

  bash -eu -c '
    source "$1"
    summarize warn
  ' _ "${BASH_SOURCE[0]}"
}

if [[ ${BASH_SOURCE[0]} == "$0" ]]; then
  main "$@"
fi

# Exercise: remove local from summarize. Which assertion fails?
