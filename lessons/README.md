# Hands-on Bash lessons

From the repository root, start with:

```bash
./lessons/01_strict_mode_and_exit_codes.sh
```

Read the script before running it, predict the output, then try the exercise
at the end. These examples require Bash and standard Linux tools, not Omarchy
or administrative access.

| Lesson | Run from the repository root | What to watch for |
| --- | --- | --- |
| 01 — Strict mode and exit codes | [01_strict_mode_and_exit_codes.sh](01_strict_mode_and_exit_codes.sh) | Exit codes 0, 1 and 2, and failures handled in an `if` |
| 02 — Quoting and word splitting | [02_quoting_and_word_splitting.sh](02_quoting_and_word_splitting.sh) | One quoted argument versus two unquoted words |
| 03 — Parameter expansion | [03_parameter_expansion.sh](03_parameter_expansion.sh) | Prefix/suffix removal and unset versus empty defaults |
| 04 — Arrays and associative arrays | [04_arrays_and_associative_arrays.sh](04_arrays_and_associative_arrays.sh) | Shared array indices and named counters |
| 05 — Functions, locals and sourcing | [05_functions_locals_and_sourcing.sh](05_functions_locals_and_sourcing.sh) | Local variables and a source guard |
| 06 — Pipelines and manifest parsing | [06_pipelines_and_manifest_parsing.sh](06_pipelines_and_manifest_parsing.sh) | `IFS`, remainder fields, subshells and `pipefail` |
| 07 — Traps and temp files | [07_traps_and_temp_files.sh](07_traps_and_temp_files.sh) | A single-quoted `EXIT` trap that removes a fixture |
| 08 — Testing Bash with stubs | [08_testing_bash_with_stubs.sh](08_testing_bash_with_stubs.sh) | Test both output and exit codes with a substituted dependency |
