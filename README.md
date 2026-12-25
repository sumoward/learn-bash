# Learn Bash — omarchy-check

I use this repository as my learning and showcase space for Bash. The
sample app is **omarchy-check**, an idempotent bootstrap checker for a
fresh [Omarchy](https://omarchy.org) (Arch + Hyprland) install: it
audits the machine against a manifest of commands, config paths,
environment variables and user services, reports what is missing with
the fix for each item, and can print a repair script — but it never
changes anything itself, so it is safe to run twice, or on a finished
machine, or in CI.

## What it does

1. **Audit** — `bin/omarchy-check` reads `share/checks.conf`
   (`kind|target|severity|fix` lines: `command`, `file`, `dir`, `env`,
   `service`) and prints PASS/WARN/FAIL per check. Missing *required*
   items fail (exit 1); missing *optional* items only warn. Invalid
   manifest rows fail regardless of severity. Usage errors exit 2.
2. **Fix script** — `--fix-script` prints de-duplicated repair commands
   for checks that did not pass. The bundled manifest uses idempotent
   commands such as `pacman -S --needed` and `mkdir -p`. Only review
   and run generated fixes from manifests you trust: fix fields are
   copied as shell code, not verified or executed by the checker.
3. **JSON** — `--json` for scripting and CI; `--quiet` for just the
   summary line; `--root DIR` audits a fixture home instead of `$HOME`
   (that is how the tests work); `--config FILE` swaps the manifest.

## Why Bash, why this shape

Shell glue is the daily-driver skill on a Linux desktop, and a
bootstrap checker is exactly the program Bash is for: probing
`command -v`, testing paths, reading the environment, calling
`systemctl`, formatting a report. The interesting Bash decisions:

- `set -uo pipefail` **without** `-e` in the checker — a failed check
  is data, not a reason to die — while the *generated* fix script gets
  the full `set -euo pipefail`, because there a failure should stop
  the run. Knowing which script wants which is the lesson.
- `lib/checks.sh` is sourced and sets no shell options (a library that
  flips `set -e` on its caller is a trap); results live in parallel
  indexed arrays with associative-array counters, Bash's substitute
  for structs.
- The manifest is parsed with an `IFS='|' read` loop. The last variable
  captures the rest of the line, which lets fix commands contain `||`.
- The demo uses an `EXIT` trap to clean up its fixture; the checker itself
  needs no scratch directory. Colour is TTY-only and honours `NO_COLOR`;
  the entry point only runs when executed (`BASH_SOURCE` vs `$0`).

## Run it

```bash
git clone https://github.com/sumoward/learn-bash
cd learn-bash
./bin/omarchy-check             # audit this machine (read-only)
./bin/omarchy-check --fix-script # print repairs, run nothing
./examples/demo.sh              # run against a temporary fixture home
```

Requires Bash 4.3+ and GNU coreutils on Linux. If `systemctl` is absent,
service checks are skipped with a warning. If it is present but has no
working user session and returns no state, the checker reports the service
as disabled: required checks fail and optional checks warn.

Manifest `file` and `dir` targets are relative to the audited root (an
optional `~/` prefix is stripped). Parent components and paths resolving
outside the root are rejected. Environment checks report the variable's
value, so don't add secret variables to a manifest whose report will be shared.

Terminal demo (fixture home, Waybar not installed yet — full output in
[`examples/demo-output.txt`](examples/demo-output.txt)):

```text
$ omarchy-check --root <fixture-home>
PASS command  git                          <fixture>/bin/git
...
FAIL command  waybar                       not on PATH
     fix: sudo pacman -S --needed --noconfirm waybar
WARN env      EDITOR                       unset or empty
     fix: grep -qx 'export EDITOR=nvim' "$HOME/.bashrc" || echo 'export EDITOR=nvim' >> "$HOME/.bashrc"
13 passed, 9 warnings, 2 failed (root: <fixture>/home)
```

## Tests

```bash
bats tests/        # 21 tests; Python 3 validates JSON
shellcheck -x bin/omarchy-check lib/checks.sh examples/demo.sh lessons/*.sh
./examples/demo.sh >/dev/null
for lesson in lessons/*.sh; do "$lesson" || break; done
```

Tests never touch the real machine: `--root`, a stub `bin/` on `PATH`
and `OMARCHY_CHECK_SYSTEMCTL` provide the fixtures. The suite covers
exit codes, repeated runs, invalid manifest input, JSON escaping,
generated-script syntax and service states. [GitHub Actions](.github/workflows/ci.yml)
runs lint, tests, the demo and all eight lessons on pushes and pull requests.

## Layout

1. `bin/omarchy-check` — CLI: option parsing, report/JSON/fix modes,
   and exit codes.
2. `lib/checks.sh` — sourced core: check functions, manifest parser,
   JSON escaping, fix-script generation.
3. `share/checks.conf` — the default Omarchy manifest; copy and edit.
4. `tests/omarchy-check.bats`, `examples/demo.sh` — tests and demo.
5. [`lessons/`](lessons/README.md) — eight executable exercises from
   strict mode and quoting to manifest parsing, traps and testing with stubs.
6. `wiki/` — [Home](wiki/Home.md), [Setup and Build](wiki/Setup-and-Build.md),
   [Topics and Structure](wiki/Topics-and-Structure.md),
   [Learning Notes](wiki/Learning-Notes.md),
   [AI Lessons Learned](wiki/AI-Lessons-Learned.md), and [_Sidebar](wiki/_Sidebar.md).
   The original Build Log and Ideas are also preserved.

## Licence

MIT — see [LICENSE](LICENSE). Community files: [CONTRIBUTING](CONTRIBUTING.md),
[CODE_OF_CONDUCT](CODE_OF_CONDUCT.md), [SECURITY](SECURITY.md),
[ACCESSIBILITY](ACCESSIBILITY.md).
