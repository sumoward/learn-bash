# Build Log — Day 9, 2026-12-25

1. Verified live repo first: scaffold-only at `8cd0bff` (README,
   LICENSE, CONTRIBUTING, SECURITY, ACCESSIBILITY, plain
   CODE_OF_CONDUCT, issue/PR templates, wiki seeds) — no sample app,
   no duplicate push. Community files left untouched.
2. Fetched portable Bats 1.11.0 and ShellCheck 0.10.0 (Bash 5.2 was
   already installed; the test/lint tools were not).
3. Built `bin/omarchy-check` + `lib/checks.sh` + `share/checks.conf`:
   manifest-driven audit (command/file/dir/env/service), required vs
   optional severity, `--json`, `--fix-script`, `--root`, `--quiet`,
   exit codes 0/1/2, trap-cleaned temp dir, TTY-only colour.
4. 12 Bats tests pass (fixture root, stubbed PATH and systemctl);
   ShellCheck `-x` clean on all three scripts. Demo runs against a
   fixture home and its output is committed, path-normalised.
5. CI staged at `docs/github-actions-ci.yml` (the GitHub App cannot
   write `.github/workflows/`); About description/topics are not
   exposed by the connector. Wiki sources live in `wiki/`; GitHub
   wiki-UI publish still pending a browser session, as on Days 1–8.
6. Next: Day 10 learn-powershell — Legion Pi launcher.
