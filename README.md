# adaptive_ready

Reports what stands between a Flutter project and the large-screen and foldable
rules. It only reads the project.

    dart run adaptive_ready:check [--strict] [project dir]

Exit code: 0 nothing failing, 1 a failing rule is in force (with `--strict`,
also one that is not yet), 2 nothing was checked (not a Flutter project, or bad
arguments).

No platform or Dart scanners are wired yet: the report holds only the manual
checklist.
