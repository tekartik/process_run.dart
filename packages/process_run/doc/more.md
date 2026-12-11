## ProcessCmd

Prefer [Shell](shell.md). `ProcessCmd` and `runCmd` (`package:process_run/cmd_run.dart`) are
the older command objects, still supported.

### dartbin

Helpers to call the dart binaries in a way that works cross-platforms:
* `DartCmd`: `dart <arguments>` from the SDK of the running Dart
* `PubCmd`: `dart pub <arguments>`
* `dartExecutable`, `dartSdkBinDirPath`: the path of the `dart` executable and of its folder

### process_cmd

Allow creating `ProcessCmd` object that can be run in different manner

### Sample usage

#### Using ProcessCmd

```dart
import 'dart:io';

import 'package:process_run/cmd_run.dart';

Future<void> main() async {
  // Simple echo command
  // Somehow windows requires runInShell for the system commands
  var runInShell = Platform.isWindows;

  // Run the command
  var cmd = ProcessCmd('echo', ['hello world'], runInShell: runInShell);
  await runCmd(cmd);

  // Running the command in verbose mode (i.e. display the command and stdout/stderr)
  // > $ echo "hello world"
  // > hello world
  await runCmd(cmd, verbose: true);

  // Stream the out to stdout
  await runCmd(cmd, stdout: stdout);

  // clone the command to allow other modifications
  // > $ echo "new hello world"
  // > new hello world
  await runCmd(cmd.clone()..arguments = ['new hello world'], verbose: true);

  // Calling dart
  // > $ dart --version
  // > Dart SDK version: ...
  await runCmd(DartCmd(['--version']), verbose: true);

  // Calling dart script
  // $ dart example/my_script.dart my_first_arg my_second_arg
  await runCmd(
    DartCmd(['example/my_script.dart', 'my_first_arg', 'my_second_arg']),
    commandVerbose: true,
  );

  // Calling pub
  // > $ dart pub --version
  // > Dart SDK version: ...
  await runCmd(PubCmd(['--version']), verbose: true);

  // Listing global activated packages
  // > $ dart pub global list
  // > ...
  await runCmd(PubCmd(['global', 'list']), verbose: true);
}
```

#### Low level

```dart
import 'dart:io';

import 'package:process_run/cmd_run.dart';

Future<void> main() async {
  // Simple echo command
  // Somehow windows requires runInShell for the system commands
  var runInShell = Platform.isWindows;

  // Run the command
  await runExecutableArguments('echo', ['hello world'], runInShell: runInShell);

  // Stream the out to stdout
  await runExecutableArguments(
    'echo',
    ['hello world'],
    runInShell: runInShell,
    stdout: stdout,
  );

  // Calling dart
  await runExecutableArguments(dartExecutable!, ['--version']);

  // stream the output to stderr
  await runExecutableArguments(dartExecutable!, ['--version'], stderr: stderr);

  // Listing global activated packages
  await runExecutableArguments(dartExecutable!, [
    'pub',
    'global',
    'list',
  ], verbose: true);
}
```

## Limitations

As noted in the example, windows requires `runInShell` for system commands (echo, type)
but not for regular executables (dart, git...)
