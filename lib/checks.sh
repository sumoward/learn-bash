# shellcheck shell=bash
# lib/checks.sh — core library for omarchy-check.
#
# Sourced, never executed directly. It deliberately does NOT set shell
# options: a library that flips `set -e` on its caller is a trap. The
# entry point (bin/omarchy-check) owns `set -uo pipefail`; note the
# missing `-e` — an audit tool must survive a failed check, record it,
# and keep going, so every failure here is handled explicitly.
#
# Results accumulate in global arrays (Bash has no structs; parallel
# indexed arrays plus associative counters are the idiom):
#   CHECK_KIND / CHECK_TARGET / CHECK_SEVERITY / CHECK_STATUS /
#   CHECK_DETAIL / CHECK_FIX, indexed by check number.

declare -a CHECK_KIND=() CHECK_TARGET=() CHECK_SEVERITY=()
declare -a CHECK_STATUS=() CHECK_DETAIL=() CHECK_FIX=()
declare -A CHECK_COUNTS=([pass]=0 [warn]=0 [fail]=0)

reset_checks() {
  CHECK_KIND=() CHECK_TARGET=() CHECK_SEVERITY=()
  CHECK_STATUS=() CHECK_DETAIL=() CHECK_FIX=()
  CHECK_COUNTS=([pass]=0 [warn]=0 [fail]=0)
}

# record KIND TARGET SEVERITY STATUS DETAIL FIX
record() {
  CHECK_KIND+=("$1")
  CHECK_TARGET+=("$2")
  CHECK_SEVERITY+=("$3")
  CHECK_STATUS+=("$4")
  CHECK_DETAIL+=("$5")
  CHECK_FIX+=("$6")
  CHECK_COUNTS["$4"]=$(( ${CHECK_COUNTS["$4"]:-0} + 1 ))
}

# status_for SEVERITY — a missing required thing fails, a missing
# optional thing only warns.
status_for() {
  if [[ $1 == required ]]; then printf 'fail'; else printf 'warn'; fi
}

check_command() { # TARGET SEVERITY FIX
  local target=$1 severity=$2 fix=$3 found
  if found=$(command -v -- "$target" 2>/dev/null); then
    record command "$target" "$severity" pass "$found" "$fix"
  else
    record command "$target" "$severity" "$(status_for "$severity")" \
      "not on PATH" "$fix"
  fi
}

# Paths in the manifest are relative to the audited root (usually $HOME,
# a fixture directory under --root). A leading ~/ is stripped the same way.
check_path() { # KIND(file|dir) TARGET SEVERITY FIX ROOT
  local kind=$1 target=$2 severity=$3 fix=$4 root=$5 rel=${2#'~/'}
  local path="$root/$rel" resolved canonical_root
  if [[ -z $rel || $rel == /* || /$rel/ == */../* ]]; then
    record "$kind" "$target" "$severity" fail "invalid relative path: $target" "$fix"
  elif ! IFS= read -r -d '' canonical_root < <(realpath -mz -- "$root") ||
       ! IFS= read -r -d '' resolved < <(realpath -mz -- "$path"); then
    record "$kind" "$target" "$severity" fail "cannot resolve path: $path" "$fix"
  elif [[ $resolved != "$canonical_root" && $resolved != "${canonical_root%/}/"* ]]; then
    record "$kind" "$target" "$severity" fail "path resolves outside root: $path" "$fix"
  elif [[ $kind == dir && -d $resolved ]] || [[ $kind == file && -f $resolved ]]; then
    record "$kind" "$target" "$severity" pass "$path" "$fix"
  else
    record "$kind" "$target" "$severity" "$(status_for "$severity")" \
      "missing: $path" "$fix"
  fi
}

check_env() { # TARGET SEVERITY FIX
  local target=$1 severity=$2 fix=$3
  # Indirect expansion: ${!name} reads the variable named by $name.
  if [[ ! $target =~ ^[a-zA-Z_][a-zA-Z0-9_]*$ ]]; then
    record env "$target" "$severity" fail "invalid environment variable name" "$fix"
  elif [[ -n ${!target:-} ]]; then
    record env "$target" "$severity" pass "${!target}" "$fix"
  else
    record env "$target" "$severity" "$(status_for "$severity")" \
      "unset or empty" "$fix"
  fi
}

# Services go through an overridable command so tests can stub systemctl
# (OMARCHY_CHECK_SYSTEMCTL) instead of needing a real user session.
check_service() { # TARGET SEVERITY FIX
  local target=$1 severity=$2 fix=$3 ctl=${OMARCHY_CHECK_SYSTEMCTL:-systemctl}
  if [[ $target == -* ]]; then
    record service "$target" "$severity" fail "invalid service name: $target" "$fix"
    return
  fi
  if ! command -v -- "$ctl" >/dev/null 2>&1; then
    record service "$target" "$severity" warn \
      "skipped: $ctl not available" "$fix"
    return 0
  fi
  local state
  state=$("$ctl" --user is-enabled "$target" 2>/dev/null) || state=${state:-disabled}
  if [[ $state == enabled || $state == static ]]; then
    record service "$target" "$severity" pass "$state" "$fix"
  else
    record service "$target" "$severity" "$(status_for "$severity")" \
      "user service is $state" "$fix"
  fi
}

trim_space() {
  local value=$1
  value=${value#"${value%%[![:space:]]*}"}
  printf '%s' "${value%"${value##*[![:space:]]}"}"
}

# run_manifest MANIFEST ROOT — parse `kind|target|severity|fix` lines.
run_manifest() {
  local manifest=$1 root=$2 line kind target severity fix
  reset_checks
  while IFS= read -r line || [[ -n $line ]]; do
    line=${line%$'\r'}
    [[ $line =~ ^[[:space:]]*(#|$) ]] && continue
    IFS='|' read -r kind target severity fix <<<"$line"
    kind=$(trim_space "$kind")
    target=$(trim_space "$target")
    severity=$(trim_space "$severity")
    if [[ $severity != required && $severity != optional ]]; then
      record "$kind" "$target" "$severity" fail "unknown severity in manifest: $severity" "$fix"
      continue
    fi
    if [[ -z $target ]]; then
      record "$kind" "$target" "$severity" fail "empty check target in manifest" "$fix"
      continue
    fi
    case $kind in
      command) check_command "$target" "$severity" "$fix" ;;
      file|dir) check_path "$kind" "$target" "$severity" "$fix" "$root" ;;
      env) check_env "$target" "$severity" "$fix" ;;
      service) check_service "$target" "$severity" "$fix" ;;
      *) record "$kind" "$target" "$severity" fail \
           "unknown check kind in manifest" "$fix" ;;
    esac
  done < "$manifest"
}

json_escape() { # STRING -> escaped for a JSON string literal
  local s=$1 ch code i LC_ALL=C
  s=${s//\\/\\\\}
  s=${s//\"/\\\"}
  s=${s//$'\n'/\\n}
  s=${s//$'\t'/\\t}
  s=${s//$'\r'/\\r}
  s=${s//$'\b'/\\b}
  s=${s//$'\f'/\\f}
  if [[ $s != *[[:cntrl:]]* ]]; then
    printf '%s' "$s"
    return
  fi
  for ((i = 0; i < ${#s}; i++)); do
    ch=${s:i:1}
    printf -v code '%d' "'$ch"
    if (( code < 32 )); then
      printf '\\u%04x' "$code"
    else
      printf '%s' "$ch"
    fi
  done
}

print_json() {
  local i sep=''
  printf '{\n  "summary": {"pass": %d, "warn": %d, "fail": %d},\n  "checks": [\n' \
    "${CHECK_COUNTS[pass]}" "${CHECK_COUNTS[warn]}" "${CHECK_COUNTS[fail]}"
  for i in "${!CHECK_KIND[@]}"; do
    printf '%s    {"kind": "%s", "target": "%s", "severity": "%s", "status": "%s", "detail": "%s"}' \
      "$sep" "$(json_escape "${CHECK_KIND[i]}")" \
      "$(json_escape "${CHECK_TARGET[i]}")" "$(json_escape "${CHECK_SEVERITY[i]}")" \
      "$(json_escape "${CHECK_STATUS[i]}")" "$(json_escape "${CHECK_DETAIL[i]}")"
    sep=$',\n'
  done
  printf '\n  ]\n}\n'
}

# print_fix_script — emit (never run) an idempotent repair script for
# everything that did not pass. Fixes are de-duplicated with an
# associative array; each manifest fix is written to be safe to re-run
# (`pacman -S --needed`, `mkdir -p`, `systemctl --user enable --now`).
print_fix_script() {
  local i comment
  declare -A seen=()
  printf '#!/usr/bin/env bash\n'
  printf '# Generated by omarchy-check --fix-script. Review before running.\n'
  printf '# Only run fixes from a trusted manifest.\n'
  printf 'set -euo pipefail\n\n'
  for i in "${!CHECK_KIND[@]}"; do
    [[ ${CHECK_STATUS[i]} == pass ]] && continue
    [[ -z ${CHECK_FIX[i]} ]] && continue
    [[ -n ${seen[${CHECK_FIX[i]}]:-} ]] && continue
    seen[${CHECK_FIX[i]}]=1
    printf -v comment '%s %s (%s: %s)' "${CHECK_KIND[i]}" \
      "${CHECK_TARGET[i]}" "${CHECK_STATUS[i]}" "${CHECK_DETAIL[i]}"
    comment=${comment//[$'\r\n']/ }
    printf '# %s\n%s\n\n' "$comment" "${CHECK_FIX[i]}"
  done
}
