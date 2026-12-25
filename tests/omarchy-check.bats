#!/usr/bin/env bats
# Tests for omarchy-check. Everything runs against a fixture root and a
# stub bin/ directory, so no real Omarchy machine (or root) is needed:
# PATH, --root and OMARCHY_CHECK_SYSTEMCTL are the injection points.

setup() {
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
