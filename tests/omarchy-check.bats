#!/usr/bin/env bats
# Tests for omarchy-check. Everything runs against a fixture root and a
# stub bin/ directory, so no real Omarchy machine (or root) is needed:
# PATH, --root and OMARCHY_CHECK_SYSTEMCTL are the injection points.

setup() {
  BATS_TEST_TMPDIR=${BATS_TEST_TMPDIR:-$(mktemp -d "$BATS_RUN_TMPDIR/fixture.XXXXXXXX")}
  ROOT="$BATS_TEST_TMPDIR/home"
  STUB="$BATS_TEST_TMPDIR/bin"
  mkdir -p "$ROOT/.config/hypr" "$STUB"
  touch "$ROOT/.config/hypr/hyprland.conf"
  # Stub commands that "exist" on this fake machine.
  for c in git nvim tmux rg curl ssh hyprctl waybar; do
    printf '#!/bin/sh\nexit 0\n' >"$STUB/$c"
    chmod +x "$STUB/$c"
  done
  # Stub systemctl: pipewire enabled, everything else disabled.
  cat >"$STUB/systemctl" <<'EOS'
#!/bin/sh
[ "$3" = pipewire ] && { echo enabled; exit 0; }
echo disabled; exit 1
EOS
  chmod +x "$STUB/systemctl"
  MANIFEST="$BATS_TEST_TMPDIR/checks.conf"
  cat >"$MANIFEST" <<'EOF'
# comment lines and blanks are ignored

command|git|required|sudo pacman -S --needed git
command|definitely-not-installed-xyz|required|sudo pacman -S --needed xyz
command|also-missing-xyz|optional|sudo pacman -S --needed also-xyz
dir|.config/hypr|required|mkdir -p "$HOME/.config/hypr"
file|.config/hypr/hyprland.conf|required|touch "$HOME/.config/hypr/hyprland.conf"
dir|.config/waybar|optional|mkdir -p "$HOME/.config/waybar"
env|EDITOR|optional|export EDITOR=nvim
service|pipewire|required|systemctl --user enable --now pipewire
service|wireplumber|optional|systemctl --user enable --now wireplumber
EOF
  CHECK="$BATS_TEST_DIRNAME/../bin/omarchy-check"
  export PATH="$STUB:/usr/bin:/bin"
  export OMARCHY_CHECK_SYSTEMCTL="$STUB/systemctl"
  export EDITOR=nvim
}

@test "passes, warns and fails are counted; required failure exits 1" {
  run "$CHECK" --config "$MANIFEST" --root "$ROOT"
  [ "$status" -eq 1 ]
  [[ $output == *"PASS command  git"* ]]
  [[ $output == *"FAIL command  definitely-not-installed-xyz"* ]]
  [[ $output == *"WARN command  also-missing-xyz"* ]]
  [[ $output == *"5 passed, 3 warnings, 1 failed"* ]]
}

@test "all required present exits 0 (warnings allowed)" {
  sed -i '/definitely-not-installed/d' "$MANIFEST"
  run "$CHECK" --config "$MANIFEST" --root "$ROOT"
  [ "$status" -eq 0 ]
  [[ $output == *"0 failed"* ]]
}

@test "idempotent: two runs give identical output and change nothing" {
  run "$CHECK" --config "$MANIFEST" --root "$ROOT"
  first=$output
  run "$CHECK" --config "$MANIFEST" --root "$ROOT"
  [ "$output" = "$first" ]
  [ ! -e "$ROOT/.config/waybar" ]
}

@test "--json is valid JSON with summary and per-check status" {
  run "$CHECK" --config "$MANIFEST" --root "$ROOT" --json
  [ "$status" -eq 1 ]
  echo "$output" | python3 -m json.tool >/dev/null
  [[ $output == *'"summary": {"pass": 5, "warn": 3, "fail": 1}'* ]]
  [[ $output == *'"target": "git", "severity": "required", "status": "pass"'* ]]
}

@test "--fix-script prints idempotent fixes only for non-passing checks" {
  run "$CHECK" --config "$MANIFEST" --root "$ROOT" --fix-script
  [[ $output == *"set -euo pipefail"* ]]
  [[ $output == *"sudo pacman -S --needed xyz"* ]]
  [[ $output == *'mkdir -p "$HOME/.config/waybar"'* ]]
  [[ $output != *"pacman -S --needed git"* ]]
  # The generated script must at least parse.
  echo "$output" | bash -n
}

@test "fix lines containing pipes survive manifest parsing" {
  printf 'env|NOPE_UNSET_XYZ|optional|grep -q x f || echo x >> f\n' >>"$MANIFEST"
  run "$CHECK" --config "$MANIFEST" --root "$ROOT" --fix-script
  [[ $output == *"grep -q x f || echo x >> f"* ]]
}

@test "unknown check kind is a failure, not a crash" {
  printf 'frobnicate|thing|required|\n' >>"$MANIFEST"
  run "$CHECK" --config "$MANIFEST" --root "$ROOT"
  [ "$status" -eq 1 ]
  [[ $output == *"unknown check kind"* ]]
}

@test "usage errors exit 2" {
  run "$CHECK" --nonsense
  [ "$status" -eq 2 ]
  run "$CHECK" --config "$BATS_TEST_TMPDIR/nope.conf" --root "$ROOT"
  [ "$status" -eq 2 ]
  run "$CHECK" --config "$MANIFEST" --root "$BATS_TEST_TMPDIR/nope"
  [ "$status" -eq 2 ]
}

@test "--help exits 0 and documents exit codes" {
  run "$CHECK" --help
  [ "$status" -eq 0 ]
  [[ $output == *"Exit codes"* ]]
}

@test "--quiet prints only the summary" {
  run "$CHECK" --config "$MANIFEST" --root "$ROOT" --quiet
  [ "${#lines[@]}" -eq 1 ]
  [[ $output == *"passed"* ]]
}

@test "library can be sourced without running main; json_escape works" {
  run bash -c '
    source "$1/../lib/checks.sh"
    json_escape "a\"b\\c"
    echo
    status_for required; echo; status_for optional
  ' _ "$BATS_TEST_DIRNAME"
  [ "$status" -eq 0 ]
  [ "${lines[0]}" = 'a\"b\\c' ]
  [ "${lines[1]}" = "fail" ]
  [ "${lines[2]}" = "warn" ]
}

@test "default manifest parses and audits a fixture root" {
  mkdir -p "$ROOT/.config/waybar"
  run "$CHECK" --root "$ROOT"
  # git/nvim/etc are stubbed, walker/ghostty/tailscale are not: the
  # required set passes, so exit 0 with some warnings.
  [ "$status" -eq 0 ]
  [[ $output == *"0 failed"* ]]
}

@test "invalid environment variable names are rejected before lookup" {
  printf '%s\n' 'env|not-an-identifier|optional|' 'env|values[0]|required|' >"$MANIFEST"
  run "$CHECK" --config "$MANIFEST" --root "$ROOT"
  [ "$status" -eq 1 ]
  [[ ${lines[0]} == *"invalid environment variable name"* ]]
  [[ ${lines[1]} == *"invalid environment variable name"* ]]
  [[ $output == *"0 passed, 0 warnings, 2 failed"* ]]
}

@test "file and directory targets cannot escape the audited root or be empty" {
  mkdir "$ROOT/..hidden"
  ln -s "$BATS_TEST_TMPDIR" "$ROOT/outside"
  printf '%s\n' 'dir|..hidden|required|' 'dir|..|optional|' 'dir|../home|required|' \
    'dir|.config/../.config|required|' 'dir|.config/..|required|' \
    'dir|~//|required|' 'dir|/|required|' 'dir|~/|required|' \
    'dir||optional|' 'dir|outside|required|' >"$MANIFEST"
  run "$CHECK" --config "$MANIFEST" --root "$ROOT"
  [ "$status" -eq 1 ]
  [[ ${lines[0]} == PASS* ]]
  for line in "${lines[@]:1:7}"; do
    [[ $line == *"invalid relative path"* ]]
  done
  [[ $output == *"empty check target in manifest"* ]]
  [[ $output == *"path resolves outside root"* ]]
  [[ $output == *"1 passed, 0 warnings, 9 failed"* ]]
}

@test "manifest rejects misspelled or incomplete severities" {
  printf '%s\n' 'command|git|requried|' 'command|git|re quired|' 'command|git' >"$MANIFEST"
  run "$CHECK" --config "$MANIFEST" --root "$ROOT"
  [ "$status" -eq 1 ]
  [[ $output == *"unknown severity in manifest: requried"* ]]
  [[ $output == *"unknown severity in manifest: re quired"* ]]
  [[ $output == *"0 passed, 0 warnings, 3 failed"* ]]
}

@test "a file target with a trailing slash fails the audit" {
  printf '%s\n' 'file|.config/hypr/hyprland.conf|required|' \
    'file|.config/hypr/hyprland.conf/|required|' >"$MANIFEST"
  run "$CHECK" --config "$MANIFEST" --root "$ROOT"
  [ "$status" -eq 1 ]
  [[ ${lines[0]} == PASS*hyprland.conf* ]]
  [[ ${lines[1]} == FAIL*hyprland.conf/* ]]
  [[ $output == *"1 passed, 0 warnings, 1 failed"* ]]
}

@test "manifest accepts CRLF, field padding, and the last line without a newline" {
  printf ' \t# ignored\r\n command \t| git \t| required \t|\r\n' >"$MANIFEST"
  printf 'env | UNSET_OMARCHY_FIXTURE | optional | printf "x|y"\r' >>"$MANIFEST"
  run "$CHECK" --config "$MANIFEST" --root "$ROOT" --fix-script
  [ "$status" -eq 0 ]
  [[ $output == *$'\n printf "x|y"' ]]
}

@test "--config rejects directories but accepts process substitution" {
  run "$CHECK" --config "$ROOT" --root "$ROOT"
  [ "$status" -eq 2 ]
  [[ $output == *"cannot read manifest"* ]]
  run bash -c '"$1" --config <(printf "command|git|required|\n") --root "$2"' _ "$CHECK" "$ROOT"
  [ "$status" -eq 0 ]
  [[ $output == *"1 passed, 0 warnings, 0 failed"* ]]
}

@test "multiline service detail stays inside one generated fix comment" {
  printf '#!/bin/sh\nprintf "disabled\\r\\nsecond line\\n"\nexit 1\n' >"$STUB/systemctl"
  printf 'service|pipewire|required|:\n' >"$MANIFEST"
  run "$CHECK" --config "$MANIFEST" --root "$ROOT" --fix-script
  [ "$status" -eq 1 ]
  [[ $output != *$'\r'* ]]
  [[ $output == *$'user service is disabled  second line)\n:' ]]
  printf '%s\n' "$output" | bash -n
}

@test "--json preserves quotes, backslashes, and control characters in result fields" {
  printf 'command|git|requ"ir\\ed|\nenv|EDITOR|required|\n' >"$MANIFEST"
  export EDITOR=$'text\b\f\v\x1f\t\r\n"\\'
  run "$CHECK" --config "$MANIFEST" --root "$ROOT" --json
  [ "$status" -eq 1 ]
  python3 -c '
import json, sys
checks = json.load(sys.stdin)["checks"]
assert checks[0]["severity"] == "requ\"ir\\ed", checks[0]
assert checks[1]["detail"] == "text\b\f\v\x1f\t\r\n\"\\", checks[1]
' <<<"$output"
}

@test "run_manifest replaces previous results, including with an empty manifest" {
  EMPTY="$BATS_TEST_TMPDIR/empty"
  : >"$EMPTY"
  run bash -euc '
    source "$1/../lib/checks.sh"
    run_manifest "$2" "$3"
    first=$(print_json)
    run_manifest "$2" "$3"
    [[ $(print_json) == "$first" ]]
    run_manifest "$4" "$3"
    print_json
  ' _ "$BATS_TEST_DIRNAME" "$MANIFEST" "$ROOT" "$EMPTY"
  [ "$status" -eq 0 ]
  python3 -c '
import json, sys
assert json.load(sys.stdin) == {"summary": {"pass": 0, "warn": 0, "fail": 0}, "checks": []}
' <<<"$output"
}

@test "service checks distinguish an absent systemctl, a disabled unit, and an invalid name" {
  printf 'service|wireplumber|required|\n' >"$MANIFEST"
  OMARCHY_CHECK_SYSTEMCTL="$STUB/missing-systemctl" run "$CHECK" --config "$MANIFEST" --root "$ROOT"
  [ "$status" -eq 0 ]
  [[ $output == *"not available"* ]]
  run "$CHECK" --config "$MANIFEST" --root "$ROOT"
  [ "$status" -eq 1 ]
  [[ $output == *"user service is disabled"* ]]
  printf 'service|-wireplumber|optional|\n' >"$MANIFEST"
  run "$CHECK" --config "$MANIFEST" --root "$ROOT"
  [ "$status" -eq 1 ]
  [[ $output == *"invalid service name"* ]]
}
