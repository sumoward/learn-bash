# Setup and Build

Use Bash 4.3+ and GNU coreutils on Linux. No compilation is needed.

```bash
git clone https://github.com/sumoward/learn-bash
cd learn-bash
./examples/demo.sh
./bin/omarchy-check --quiet
```

The demo builds a fixture home and stubs tools; it does not run any repairs.
The real audit returns 0 when there are no failures, 1 for failed checks,
and 2 for usage errors. If `systemctl` is absent, service checks warn and
are skipped. If present without a working user session and it returns no
state, the checker reports disabled; required checks fail and optional
checks warn.

For development, install Bats, ShellCheck and Python 3 (JSON validation), then run:

```bash
shellcheck -x bin/omarchy-check lib/checks.sh examples/demo.sh lessons/*.sh
bats tests/
./examples/demo.sh >/dev/null
for lesson in lessons/*.sh; do "$lesson" || break; done
```

The [GitHub Actions workflow](https://github.com/sumoward/learn-bash/blob/master/.github/workflows/ci.yml)
runs lint, the test suite, the demo and every lesson.
