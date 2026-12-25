#!/usr/bin/env bash
set -euo pipefail

sample_manifest() {
  printf '%s\n' '# ignored' 'command|git|required|:' 'file|my config|optional|true || false'
}

count=0
while IFS='|' read -r kind target severity fix; do
  [[ -z $kind || $kind == '#'* ]] && continue
  printf '%s <%s> (%s) -> %s\n' "$kind" "$target" "$severity" "$fix"
  count=$((count + 1))
done < <(sample_manifest)
[[ $count == 2 ]]
printf 'parsed %s rows\n' "$count"

if false | wc -l >/dev/null; then
  exit 1
else
  printf 'pipefail sees the failed first command (exit %s)\n' "$?"
fi

# Exercise: use a pipeline into while instead of process substitution. What happens to count?
