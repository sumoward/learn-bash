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
   items fail (exit 1); missing *optional* items only warn. Usage
   errors exit 2.
2. **Fix script** — `--fix-script` prints an idempotent repair script
   (`pacman -S --needed`, `mkdir -p`, `systemctl --user enable --now`,
   de-duplicated) for everything that did not pass. It prints; you
   review and run. Nothing is ever executed for you.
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
- The manifest is parsed with an `IFS='|' read` loop — Bash's built-in
  CSV parser, where the last variable swallowing the rest of the line
  is what lets fix commands contain `||`.
- Traps clean up the temp dir on success, failure and Ctrl-C; colour
  is TTY-only and honours `NO_COLOR`; the entry point only runs when
  executed, not when sourced (`BASH_SOURCE` vs `$0`).

## Run it

```bash
git clone https://github.com/sumoward/learn-bash
cd learn-bash
chmod +x bin/omarchy-check examples/demo.sh   # snapshot pushes drop file modes
./bin/omarchy-check              # audit this machine (read-only)
./bin/omarchy-check --fix-script # print repairs, run nothing
./examples/demo.sh               # fixture demo, safe anywhere
```

Requires Bash 4.3+ (associative arrays, indirect expansion). No other
dependencies; `systemctl` checks degrade to a warning where there is
no user session.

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
bats tests/        # 12 tests, fixture root + stubbed PATH/systemctl
shellcheck -x bin/omarchy-check lib/checks.sh examples/demo.sh
```

Tests never touch the real machine: `--root`, a stub `bin/` on `PATH`
and `OMARCHY_CHECK_SYSTEMCTL` are the injection points. They cover
counting and exit codes, idempotence (two runs identical, nothing
created), JSON validity, fix-script generation (including fixes
containing pipes, and that the generated script parses), unknown
manifest kinds, and usage errors. CI is staged at
[`docs/github-actions-ci.yml`](docs/github-actions-ci.yml).

## Layout

1. `bin/omarchy-check` — CLI: option parsing, report/JSON/fix modes,
   exit codes, trap-managed temp dir.
2. `lib/checks.sh` — sourced core: check functions, manifest parser,
   JSON escaping, fix-script generation.
3. `share/checks.conf` — the default Omarchy manifest; copy and edit.
4. `tests/omarchy-check.bats`, `examples/demo.sh` — tests and demo.
5. `wiki/` — Home, Ideas, AI-Lessons-Learned and the build log.

## Licence

MIT — see [LICENSE](LICENSE). Community files: [CONTRIBUTING](CONTRIBUTING.md),
[CODE_OF_CONDUCT](CODE_OF_CONDUCT.md), [SECURITY](SECURITY.md),
[ACCESSIBILITY](ACCESSIBILITY.md).
