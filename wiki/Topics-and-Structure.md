# Topics and Structure

| File | Read it to learn |
| --- | --- |
| [bin/omarchy-check](https://github.com/sumoward/learn-bash/blob/master/bin/omarchy-check) | Option parsing with `case`, output modes, shell options and exit codes |
| [lib/checks.sh](https://github.com/sumoward/learn-bash/blob/master/lib/checks.sh) | Sourced functions, field parsing, indirect lookup, arrays and output escaping |
| [share/checks.conf](https://github.com/sumoward/learn-bash/blob/master/share/checks.conf) | Manifest rows and the difference between required and optional checks |
| [tests/omarchy-check.bats](https://github.com/sumoward/learn-bash/blob/master/tests/omarchy-check.bats) | Assertions on stdout and exit status with a temporary home and a stubbed service command |
| [examples/demo.sh](https://github.com/sumoward/learn-bash/blob/master/examples/demo.sh) | Fixture lifecycle with `mktemp` and an `EXIT` trap |

Each manifest row is `kind|target|severity|fix`. The fourth field takes
the rest of the line, including any additional pipes. Treat it as trusted
shell code if you intend to run the generated repair script; the checker
itself just prints it.

Next: [Learning Notes](Learning-Notes).
