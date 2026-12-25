#!/usr/bin/env bash
set -euo pipefail

user_service_state() {
  local ctl=${OMARCHY_CHECK_SYSTEMCTL:-systemctl}
  "$ctl" --user is-enabled "$1"
}

stub_systemctl() {
  [[ $# == 3 && $1 == --user && $2 == is-enabled ]] || return 2
  case $3 in
    pipewire) printf 'enabled\n' ;;
    *) printf 'disabled\n'; return 1 ;;
  esac
}

export OMARCHY_CHECK_SYSTEMCTL=stub_systemctl
[[ $(user_service_state pipewire) == enabled ]]
if state=$(user_service_state wireplumber); then
  exit 1
else
  [[ $? == 1 && $state == disabled ]]
fi
printf 'Both fixture cases passed without calling the real systemctl.\n'

# Exercise: enable wireplumber in the stub and update the expected status.
