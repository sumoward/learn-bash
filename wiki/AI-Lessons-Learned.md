# AI Lessons Learned — Bash

What the language taught, and what the AI got wrong or had to think
about while building omarchy-check.

## Language lessons

1. **`set -e` is a choice, not a virtue.** The checker uses
   `set -uo pipefail` without `-e`: a failed check is data, and `-e`
   would kill the audit at the first missing package. The generated
   fix script gets full `set -euo pipefail`, because there a failure
   should stop the run. Same author, same day, opposite settings —
   the script's job decides.
2. **Libraries must not set shell options.** `lib/checks.sh` sets
   nothing; flipping `set -e`/`-u` on whoever sourced you is a classic
   Bash trap. The entry point owns the options.
3. **Arrays are the data structures.** No structs: parallel indexed
   arrays per field, associative arrays for counters and fix
   de-duplication, `${!arr[@]}` to iterate indices, `${arr[@]}` to
   iterate values. Bash 4.3+ assumed and documented.
4. **`IFS='|' read -r a b c rest` is the CSV parser**, and the last
   variable swallowing the remainder (pipes included) is a feature:
   it is what lets fix commands contain `||`. There is a test pinning
   exactly that.
5. **Indirect expansion `${!name}`** reads an environment variable
   whose name came from the manifest — no `eval`, which would be an
   injection hole with a user-edited manifest.
6. **Parameter expansion replaces sed/awk for small jobs**:
   `${target#'~/'}`, `${severity//[[:space:]]/}`, and the
   `${s//\\/\\\\}` chain in `json_escape`.
7. **Exit codes are the API**: 0 pass, 1 required failure, 2 usage —
   documented, tested, and what makes the tool CI-usable. `$?` after
   a pipeline is the last command's status unless `pipefail` is set;
   the demo relies on `pipefail` so the checker's 1 survives `sed`.

## What the AI got wrong / surprises

1. The first test fixture forgot `.config/waybar`, which the default
   manifest marks *required* — the default-manifest test failed with
   exit 1 until the fixture matched the manifest. The tool was right;
   the test data was wrong. (Caught before running, by reading the
   manifest against the fixture.)
2. The demo leaked real paths (`/home/...`, `/tmp/tmp.XXX`) into the
   committed `demo-output.txt` via PASS details and fix-script
   comments. Fixed by exporting a fixture `HOME` and normalising the
   temp path with `sed` in the demo itself, so the output is
   reproducible on any machine.
3. `jq` passed in the demo from the host's `/usr/bin` even though the
   fixture never stubbed it — a reminder that `PATH` stubbing is
   additive, not a sandbox. Tests therefore assert on stubbed/missing
   names they control (`definitely-not-installed-xyz`), never on
   host-dependent tools.
4. Snapshot pushes through the GitHub connector do not preserve file
   modes, so `bin/omarchy-check` arrives non-executable; the README
   and CI both `chmod +x` first. Not a Bash lesson, but a recurring
   Day 1–9 one.
5. Unlike Days 5–8, the toolchain was already here (Bash 5.2), but
   `bats` and `shellcheck` were not; both were fetched as portable
   release tarballs (Bats 1.11.0, ShellCheck 0.10.0) rather than
   weakening the tests to a hand-rolled harness.

## Review & hardening lessons

- **No `eval` doesn't mean no evaluation.** Indirect expansion can
  interpret array subscripts. Validate the manifest target as a simple
  variable identifier before looking it up.
- **Joining paths is not containment.** Reject absolute paths and
  parent components, then resolve symlinks before checking whether the
  resulting path is inside the audited root.
- **An interpolated trap is shell code.** Quoting a pathname inside
  a trap built as a string is not safe for all pathnames. The audit
  never needed scratch space, so the trap was removed. The demo still
  needs a fixture, and expands its quoted pathname at cleanup time.
- **Staged CI is not running CI.** Move the workflow under
  [`.github/workflows/`](https://github.com/sumoward/learn-bash/blob/master/.github/workflows/ci.yml),
  track executable modes in Git, and run the lessons and demo alongside
  the assertion suite so broken examples also fail CI.
