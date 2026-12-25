# Learn Bash — Home

Sample app: **omarchy-check**, an idempotent, read-only bootstrap
checker for a fresh Omarchy install. It audits commands, config
paths, environment variables and user services against
`share/checks.conf`, reports PASS/WARN/FAIL with an idempotent fix
per problem, and can print (`--fix-script`) or JSON-encode (`--json`)
the result. It never changes the machine itself.

1. Run: `./bin/omarchy-check` (see the README for options and exit codes).
2. Demo: `./examples/demo.sh` — fixture home, safe anywhere.
3. Tests: `bats tests/` (12 tests) and `shellcheck -x` on all scripts.
4. Pages: [Ideas](Ideas), [AI-Lessons-Learned](AI-Lessons-Learned),
   [Build-Log](Build-Log).
