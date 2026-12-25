# Ideas

Extension ideas found while building omarchy-check:

1. **Version checks** — `command|nvim|required|...|>=0.10` with a
   `--version` probe per tool; version-string parsing is where Bash
   starts to hurt, which is itself a useful boundary to find.
2. **Dotfiles diff mode** — compare `~/.config/hypr` against a repo
   copy and report drift (missing/changed/extra) instead of mere
   existence.
3. **Package-group checks** — audit `pacman -Qq` against a wanted
   package list, one manifest section per machine role (Dell vs
   Legion), sharing the common core.
4. **`--apply` with confirmation** — run the fix script after showing
   it and asking, keeping the read-only default. Deliberately not in
   v1: printing first is the trust-building default.
5. **Font and group checks** — `fc-list` family presence, membership
   of `docker`/`input` groups; both are one-liners in Bash and common
   fresh-install gaps.
6. **Snapshot/compare** — `--json > before.json`, re-run after fixes,
   diff the two to prove the machine converged; the JSON mode already
   makes this a shell one-liner.
