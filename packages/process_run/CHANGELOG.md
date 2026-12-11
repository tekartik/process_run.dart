## 1.4.4+3

* Verbose `ds env var set/delete` and `shellVarOverride` (verbose by default) print only the env
  file and the variable set or deleted, never the whole environment (it was printed twice, as JSON)
* `ds` help and the example use `dart run process_run:ds` / `dart pub --version`
* Documentation fixes (README, doc, skills, dartdoc)

## 1.4.4+2

* `ShellOptions(mode: ProcessStartMode.detached)` and `detachedWithStdio`
  (the `mode` of the global `runExecutableArguments` and of `ProcessCmd`
  too) start a detached process instead of throwing a `StateError`: the run
  ends once the command started, exit code 0 (a detached process has none),
  nothing read (with `detachedWithStdio` the streams are the ones of the
  process given to `onProcess`, unless `noStdoutResult: false` asks for the
  output: the run then ends with it). `Shell.kill()` leaves such a process
* A `stdout:` or `stderr:` sink closed while the command still writes (closed
  once a `kill()` made the run throw, the command taking time to end) no
  longer throws an unhandled `Cannot add event after closing`: it gets
  nothing more
* `ShellLinesController.stream`, `shellStreamLines`: a line that is not in
  the encoding is no longer dropped (and printed as bytes on stdout): it is
  read as UTF-8, its malformed sequences replaced by U+FFFD
* A `stdin:` given with `ProcessStartMode.inheritStdio` is ignored (the
  process has the terminal), it threw when its first data came
* A command that closes its input (or ends) before reading all of the
  `stdin:` given no longer throws an unhandled `SocketException` (broken
  pipe) when more input comes: the rest is dropped
* `noStdoutResult` / `noStderrResult` (`ShellOptions`, global
  `runExecutableArguments`): the output is still read and goes to the
  `stdout:` / `stderr:` sinks (the terminal with `verbose`), it is only left
  out of the result. It was never read: a sink given got nothing (a stream
  of raw samples read from it stayed empty), nothing was shown, and a command
  writing more than a pipe holds blocked. Not with `detachedWithStdio`,
  whose streams stay the ones of the process given to `onProcess`
* Doc and skill: what replaces each use of `dart:io` `Process.run` and
  `Process.start` (no input, detached start, exit code before the end of the
  output, kill keeping the result of the run)

## 1.4.3

* `sharedStdIn`: the end of input (and errors) reaches its subscribers. A
  command given `stdin: sharedStdIn` gets its end of input, it hung (or the
  program quit silently at the read, exit code 0); `prompt`, `promptConfirm`
  and `nextLine` throw a `StateError` at the end of input (stdin a pipe or
  `/dev/null`). `terminate()` no longer hangs on input typed while nobody
  listened
* `shellArgument`, `shellArguments`, `shellJoin`: on posix an argument holding
  a backslash is quoted and escaped, and an argument starting with `#` is
  quoted, so that `Shell.run` reads them back
* `shellStreamLines`, `ShellLinesController.stream`: a listener pausing
  (`await for`) no longer gets each line twice
* `Shell.kill()`: a command killed while it starts is killed even when the
  shell ran a new command since, and that new command keeps running (on
  Windows the taskkill ended it); on Windows the taskkill command no longer
  shows in the shell output
* `stdoutAsUint8List`, `stderrAsUint8List`, `pipe()`: support the output of a
  run without encoding
* `Shell.run`: a last command ending with ` \` or ` ^` is run
* `ds env path/var/alias`: editing a key with an inline value
  (`path: ~/bin`, `var: {A: b}`) no longer corrupts the env file
* Doc and skill: driving a program with `Shell` and `ShellLinesController`
  (its stdin and its stdout lines) instead of `dart:io` `Process.start`

## 1.4.2

* Add `ShellProcesses` (`shell.dart`), any process of the machine by its pid
  on Linux, macOS and Windows: `findByExecutable` (the running processes of an
  executable file), `descendantsOf` (the children of a process, their
  children...), `isRunning` and `kill` (sigterm, then sigkill after a
  timeout, with the descendants when `tree` is true)
* Behavior change: `Shell.kill()` without a signal (its signal is now
  nullable, `kill([ProcessSignal? signal])`) kills the command and all its
  descendants, `sigterm` first then `sigkill` for the ones still running after
  5 seconds (in the background); on Windows the whole tree at once
  (`taskkill /t /f`). It sent `sigterm` to the command only, its children kept
  running. An explicit signal keeps the previous behavior
  (`kill(ProcessSignal.sigterm)` signals the command only)
* `Shell.kill(ProcessSignal.sigkill)` kills all the descendants of the
  running command on Linux and macOS (`pkill -P` sent sigterm to its direct
  children only: grandchildren, such as the browser of `flutter test`, kept
  running)

## 1.4.1+1

* Reading an env file is tolerant for values written as is before 1.4.0: an
  invalid value such as `a: b` no longer makes the whole file unreadable, and an
  unquoted number, boolean or empty value keeps its text (`007`, `1.50`, an empty
  value used to read back as `7`, `1.5` and `null`)
* `Shell.kill` writes its `killing ...` line only when the shell shows its
  commands (`verbose` or `commandVerbose`), to the shell's `stderr` when one is
  given (it always went to the process stderr)
* Add `bin/ds.dart` (the `ds` executable now points to it) so that `dart run process_run:ds` works,
  `process_run:shell` still does; the docs mention `dart install process_run`

## 1.4.0

* Behavior change: a shell created with `includeParentEnvironment: false` keeps
  its environment after `cd`, `pushd`, `shellVarOverride` and `pipe` (the
  parent environment came back)
* Fix `pipe` and `ShellProcessResults.shell` (stack overflow), the piped command
  now gets the output as its input, ended
* Fix `onProcess` ignored by `runExecutableArguments` (top-level and `Shell`)
* Fix `userLoadEnv` and `userLoadEnvFile` losing the aliases, `userLoadEnv(aliases:)`
  is now applied
* Fix `runExecutableArgumentsSync(throwOnError: true)` not throwing
* Fix aliases applied twice in `runSync`, `runExecutableArgumentsSync` and
  `runCommandSync`
* `ds env var set` and `ds env alias set` quote the value when needed so that a
  value such as `a: b` no longer corrupts the env file; a var that cannot be set
  in the local file is no longer written
* Fix `ShellEnvironment ==` (always false)
* `runCmd` uses `ProcessCmd.mode`, `devRunCmd` uses its `stdout`
* `popd` and the comments use the shell `stdout`
* `ds env --info` and `ds env alias delete --verbose` display the aliases

## 1.3.7

* Add `DartToolPaths` and the `pubCachePath`, `pubCacheBinPath`, `dartDataHomePath`,
  `dartInstallPath` and `dartInstallBinPath` getters: where `dart pub global activate`
  and `dart install` put their files on Linux, macOS and Windows, with the `PUB_CACHE`
  and `DART_DATA_HOME` overrides

## 1.3.6

* Add `process-run-environment`, `process-run-shell` and `process-run-tools` agent skills in `skills/`, installable with `dart run skills@ get`

## 1.3.5

* Support nested aliases (an alias can refer to another alias) when resolving
  the executable of a command, in `Shell.run` and `ds run <alias> <arguments>`
* Linux/macOS only: fallback on the user shell aliases when a command cannot
  be resolved, so that `ds run ll` works with `alias ll='ls -alF'` defined in
  `~/.bashrc`, `~/.zshrc`... The shell is read from the `SHELL` environment
  variable (`bash`, `zsh`, `sh`, `dash`, `ash` and `ksh` variants are
  supported), an unsupported shell (`fish`...) means no fallback. Can be
  turned off using `userShellAliasEnabled`
* `ds run --info` also dumps the aliases

## 1.3.4+1

* Requires dart 3.12
* Fixes `ShellBinCommand.verbose` flag resolution

## 1.3.3+1

* Add `ShellCommand`, `ShellCommandRunOption` and `Shell.runCommand`

## 1.3.2

* Add `ShellProcessResult` and `ShellProcessResults` for proper output decoding
* Add experiment `pipe` feature to use on `Shell.run`

## 1.3.1+1

* Add `command` info to `ShellException` and `toDebugString()` helper

## 1.3.0

* ShellContext export
* Requires dart 3.10

## 1.2.4

* Allow running in a zoned environment context.

## 1.2.3

* Requires dart 3.7

## 1.2.2+1

* Special kill behavior on linux, mac and windows when using sigkill (kills all children too)
* Export `ShellOnProcessCallback`

## 1.2.1+1

* Add `ShellLinesController.binaryStream` to allow processing binary data and allow using it for stdin.
* Fix `--user` flag handling in `ds` executable.

## 1.2.0+3

* Export ShellBinCommand
* requires dart 3.5

## 1.1.0

* Remove deprecated methods

## 1.0.0+3

* add `ShellStdio` and `shellStdioLinesGrouper` to allow grouping stdout and stderr lines by zones.

## 0.14.2

* add `noStdoutResult` and `noStderrResult` to `ShellOptions` and `runExecutableArguments` to avoid out of memory for 
  very long output

## 0.14.1+3

* add `runSync` and `runExecutableArgumentsSync` to global space and to `Shell`

## 0.14.0+1

* No longer replace `\` by `\\` before splitting arguments
* Fix backslash handling when splitting a command with a different behavior on Windows and Mac/Linux 
  (backslash is not an escape character on Windows)

## 0.13.3+1

* Fix finding `flutter` on windows in unit tests
* Remove `charcode` dependency.
* Propage added errors in `ShellLinesController`

## 0.13.2

* Export `stringToArguments` in `shell.dart`

## 0.13.1

* Dart 3 only

## 0.13.0

* Dart 3 support

## 0.12.5+3

* Fix `clone` in `ShellMixin`.

## 0.12.5

* requires dart sdk 2.18
* strict-casts support

## 0.12.3+2

* Cache shellEnvironment when set
* dart 2.14 lints
* Resolve relative executable according to working directory

## 0.12.1+1

* Add `ProcessRunProcessResultExt` helper.
* Add `onProcess` callback for Shell run actions.
* Don't flush stdout/stderr in Windows release mode as it hangs

## 0.12.0+1

* `nnbd` support

## 0.11.2+8

* Add `ShellEnvironment` utility, allowing adding vars, path and alias
* Add `ds` (shell binary) executable for manipulating environment used in `Shell` from the command line
* Fix verbose non ASCII character output

## 0.11.1

* Add `ShellLinesController` utility
* Export `which` from `shell` and utilities.
* Test on all platforms using GitHub actions.

## 0.11.0+2

* More stuff in process_run: run, outLines and errLines on List<ProcessResult>

## 0.10.12+3

* Handle dart/pub binary path resolution next to flutter for SDK 2.9+
* Add `Shell.runExecutableArguments`
* Fix: `runInShell` no longer forced to true on Windows for executable with `.exe` extension

## 0.10.10

* Add `prompt`, `promptTerminate`, `promptConfirm` to `shell.dart`. Export `sharedStdIn` from package `io`

## 0.10.9+2

* Add `dartChannel`

## 0.10.8

* Add `Shell.path` property

## 0.10.7

* Add `getDartBinVersion`, `getFlutterBinVersion`, `getFlutterBinChannel` and `getPackageVersion`
* User pedantic 1.9
* Find flutter bin compared to running dart sdk

## 0.10.4+1

* Android support
* Fix shell run commands un multiple lines

## 0.10.3

* now the userEnvironment is used by default in shell. Use platformEnvironment for the raw environment.
* add shell run command to run a command with user loaded vars and paths
* add `userLoadConfigFile` to load any `.yaml` file
* add `getFlutterVersion`

## 0.10.2

* add `shell` binary allowing editing the environment file on MacOS/Windows and Linux

## 0.10.1

* add `userPaths` and `userEnvironment` access and allow overriding for finding executable and passing env variable
to callee

## 0.10.0

* feat: add Shell class and features
* try to resolve single command everywhere

## 0.9.0

* fix: which now returns the full path on linux

## 0.8.0

* Deprecate old commands helper dartCmd, pubCmd... to use constructors instead
  (DartCmd, PubCmd...)
* Add webdev and pbr command 

## 0.7.0

* add flutter command support
* add Windows support
* add which utility

## 0.6.0

* dart2 support

## 0.5.6

* supports `implicit-casts: false`

## 0.5.5

* when using io.stdout and io.stderr, flush them when running a command

## 0.5.4

* Fix handling of stdin

## 0.5.2

* fix dart2js to have a libraryRoot argument
* add dartdevc

## 0.5.1

* fix devRun

## 0.5.0

* deprecated connectStdout and connectStrerr in ProcessCmd
* add stdin, stdout, verbose and commandVerbose parameter for run

## 0.4.0

* add stdin and deprecated buggy connectStdin

## 0.3.3

* add argumentToString to handle basic quote or double quote

## 0.3.2

* fix dartdoc to add --packages argument along with the snapshot

## 0.3.0

* Add runCmd (cmd_run library)

## 0.2.0

* Add ProcessCmd

## 0.1.0

* Initial version, run and dartbin utilities
