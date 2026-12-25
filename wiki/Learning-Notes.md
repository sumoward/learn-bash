# Learning Notes

Work through the [eight runnable lessons](https://github.com/sumoward/learn-bash/blob/master/lessons/README.md)
in order. Read each script, predict the output, run it, and then make the
change suggested in its exercise.

1. **Errors are data.** Distinguish a missing item (1) from incorrect
   usage (2). Try an explicit status check before adding `set -e`.
2. **Quote arguments.** Pass a path containing spaces to a function and
   count how many arguments arrive with and without quotes.
3. **Parse a small format.** Run the manifest lesson and check which field
   keeps `||`. Try piping into the loop, then compare the final counter.
4. **Test without the real system.** Swap the service command for a stub
   with one enabled and one disabled unit. Assert both the text and the
   return code.

For a final exercise, create a temporary manifest with a missing optional
command, run the checker in text and JSON modes, then mark the command
required and compare the exit codes. You do not need to install anything.
See [Topics and Structure](Topics-and-Structure) for the corresponding code.
