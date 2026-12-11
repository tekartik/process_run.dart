import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:process_run/shell.dart';
import 'package:process_run/src/platform/platform.dart';
import 'package:process_run/src/shell_context_common.dart';
import 'package:process_run/src/shell_process_result.dart';
import 'package:process_run/src/shell_utils_common.dart';

/// shell debug flag (dev only)
var shellDebug = false; // devWarning(true); // false

/// Multiplatform Shell utility to run a script with multiple commands.
///
/// Extra path/env can be loaded using ~/.config/tekartik/process_run/env.yaml
///
/// ```
/// path: ~/bin
/// ```
///
/// or
///
/// ```
/// path:
///   - ~/bin
///   - ~/Android/Sdk/tools/bin
/// env:
///   ANDROID_TOP: ~/Android
///   FIREBASE_TOP: ~/.firebase
/// ```
///
/// A list of ProcessResult is returned
abstract class ShellCore {
  /// Kills the current running process.
  ///
  /// Without [signal], kills the command and all its descendants: `sigterm`
  /// first, then `sigkill` for the ones still running after 5 seconds. With
  /// [signal], sends it to the command only (`ProcessSignal.sigkill` kills
  /// its descendants too).
  ///
  /// Returns `true` if the signal is successfully delivered to the process.
  /// Otherwise the signal could not be sent, usually meaning,
  /// that the process is already dead.
  bool kill([ProcessSignal? signal]);

  /// Run one or multiple plain text command(s).
  ///
  /// Commands can be splitted by line.
  ///
  /// Commands can be on multiple line if ending with ` ^` or `` \``. (note that ``\``
  /// must be escaped too so you might have to enter ``\\``).
  ///
  /// Returns a list of executed command line results.
  ///
  /// [onProcess] is called for each started process.
  Future<List<ProcessResult>> run(
    String script, {
    ShellOnProcessCallback? onProcess,
  });

  /// Run a single [command].
  ///
  /// Returns a process result (or throw if specified in the shell).
  Future<ShellProcessResult> runCommand(
    ShellCommand command, {
    ShellCommandRunOptions? options,
  });

  /// Run one or multiple plain text command(s).
  ///
  /// Returns a [ShellProcessResults] which is a list of [ShellProcessResult].
  Future<ShellProcessResults> runScript(
    String script, {
    ShellCommandRunOptions? options,
  });

  /// Run a single [executable] with [arguments], resolving the [executable] if needed.
  ///
  /// Returns a process result (or throw if specified in the shell).
  ///
  /// [onProcess] is called for each started process.
  Future<ProcessResult> runExecutableArguments(
    String executable,
    List<String> arguments, {
    ShellOnProcessCallback? onProcess,
  });

  /// Create new shell at the given path
  Shell cd(String path);

  /// Get the shell path, using workingDirectory or current directory if null.
  String get path;

  /// Create a new shell at the given path, allowing popd on it
  Shell pushd(String path);

  /// Pop the current directory to get the previous shell
  /// throw State error if nothing in the stack
  Shell popd();

  /// override in local (default) or user settings, null means delete,
  /// [local] defaults to true.
  Future<Shell> shellVarOverride(String name, String? value, {bool? local});

  /// Clone a new shell with the given options.
  Shell cloneWithOptions(ShellOptions options);

  /// Shell options.
  ShellOptions get options;

  /// Shell context.
  ShellContext get context;
}

/// Sync version of [ShellCore].
abstract class ShellCoreSync {
  /// Run a single [command] synchronously.
  ///
  /// Returns a process result (or throw if specified in the shell).
  ShellProcessResult runCommandSync(ShellCommand command);

  /// Run one or multiple plain text command(s).
  ///
  /// Commands can be split by line.
  ///
  /// Commands can be on multiple line if ending with ` ^` or `` \``.  (note that ``\``
  /// must be escaped too so you might have to enter ``\\``).
  ///
  /// Returns a list of executed command line results.
  ///
  /// Compared to the async version, it is not possible to kill the spawn process nor to
  /// feed any input.
  List<ProcessResult> runSync(String script);

  /// Run a single [executable] with [arguments], resolving the [executable] if needed.
  ///
  /// Returns a process result (or throw if specified in the shell).
  ///
  /// Compared to the async version, it is not possible to kill the spawn process nor to
  /// feed any input.
  ProcessResult runExecutableArgumentsSync(
    String executable,
    List<String> arguments,
  );
}

/// Shell options.
class ShellOptions {
  /// [_throwOnError] means that if an exit code is not 0, it will throw an error
  ///
  /// Unless specified [_runInShell] will be false. However on windows, it will
  /// default to true for non .exe files
  ///
  /// If [commentVerbose] is true (default false), the comment lines of the
  /// script are displayed too ([verbose] alone does not display them).
  ///
  /// If [_noStdoutResult] is true, stdout will be null in the ProcessResult result
  /// of the run command (runSync will still contain it). The output still goes
  /// to [stdout] (the terminal when [verbose]), never kept in memory.
  ///
  /// If [_noStderrResult] is true, stderr will be null in the ProcessResult result
  /// of the run command (runSync will still contain it). The output still goes
  /// to [stderr] (the terminal when [verbose]).
  ShellOptions({
    this._throwOnError = true,
    this._workingDirectory,
    Map<String, String>? environment,
    bool includeParentEnvironment = true,
    this._runInShell,
    this._stdoutEncoding = systemEncoding,
    this._stderrEncoding = systemEncoding,
    this._stdin,
    this._stdout,
    this._stderr,
    bool verbose = true,
    // Default to true
    bool? commandVerbose,
    // Default to false
    bool? commentVerbose,
    this._noStdoutResult,
    this._noStderrResult,
    // Process start mode
    ProcessStartMode? mode,
  }) : _includeParentEnvironment = includeParentEnvironment,
       _verbose = verbose,
       _commandVerbose = commandVerbose ?? verbose,
       _commentVerbose = commentVerbose ?? false,
       _mode = mode ?? ProcessStartMode.normal {
    _environment = ShellEnvironment.full(
      environment: environment,
      includeParentEnvironment: includeParentEnvironment,
    );
  }
  final bool _throwOnError;
  final String? _workingDirectory;

  /// Kept for [clone], the environment does not get the parent one back.
  final bool _includeParentEnvironment;

  final bool? _runInShell;
  final Encoding? _stdoutEncoding;
  final Encoding? _stderrEncoding;
  final Stream<List<int>>? _stdin;
  final StreamSink<List<int>>? _stdout;
  final StreamSink<List<int>>? _stderr;
  final bool _verbose;
  final bool _commandVerbose;
  final bool _commentVerbose;
  final bool? _noStdoutResult;
  final bool? _noStderrResult;
  final ProcessStartMode _mode;

  late final ShellEnvironment? _environment;

  /// Specified working directory (null for not specified).
  String? get workingDirectory => _workingDirectory;

  /// Full environment used (including parent environment).
  ShellEnvironment get environment => _environment!;

  /// stdout.
  StreamSink<List<int>>? get stdout => _stdout;

  /// stderr.
  StreamSink<List<int>>? get stderr => _stderr;

  /// stdin.
  Stream<List<int>>? get stdin => _stdin;

  /// stdout encoding.
  Encoding? get stdoutEncoding => _stdoutEncoding;

  /// stderr encoding.
  Encoding? get stderrEncoding => _stderrEncoding;

  /// Modes for running a new process.
  ProcessStartMode get mode => _mode;

  /// True if commands are displayed.
  bool get commandVerbose => _commandVerbose;

  /// True if comments are displayed.
  bool get commentVerbose => _commentVerbose;

  /// True if runInShell is specified.
  bool? get runInShell => _runInShell;

  /// True if verbose is turned on.
  bool get verbose => _verbose;

  /// True if it should throw if an error occurred.
  bool get throwOnError => _throwOnError;

  /// True if ProcessResult should not contain stdout
  bool? get noStdoutResult => _noStdoutResult;

  /// True if ProcessResult should not contain stderr
  bool? get noStderrResult => _noStderrResult;

  /// Create a new shell options
  ShellOptions clone({
    bool? throwOnError,
    String? workingDirectory,
    bool? runInShell,
    Encoding? stdoutEncoding,
    Encoding? stderrEncoding,
    Stream<List<int>>? stdin,
    StreamSink<List<int>>? stdout,
    StreamSink<List<int>>? stderr,
    bool? verbose,
    bool? commandVerbose,
    bool? commentVerbose,
    bool? noStdoutResult,
    bool? noStderrResult,
    ShellEnvironment? shellEnvironment,
    ProcessStartMode? mode,
  }) {
    return ShellOptions(
      verbose: verbose ?? _verbose,
      runInShell: runInShell ?? _runInShell,
      commandVerbose: commandVerbose ?? _commandVerbose,
      commentVerbose: commentVerbose ?? _commentVerbose,
      stderr: stderr ?? _stderr,
      stderrEncoding: stderrEncoding ?? _stderrEncoding,
      stdin: stdin ?? _stdin,
      stdout: stdout ?? _stdout,
      stdoutEncoding: stdoutEncoding ?? _stdoutEncoding,
      throwOnError: throwOnError ?? _throwOnError,
      workingDirectory: workingDirectory ?? _workingDirectory,
      environment: shellEnvironment ?? _environment,
      includeParentEnvironment: _includeParentEnvironment,
      noStdoutResult: noStdoutResult ?? _noStdoutResult,
      noStderrResult: noStderrResult ?? _noStderrResult,
      mode: mode ?? _mode,
    );
  }
}

/// Which common implementation
Future<String?> which(
  String command, {
  ShellEnvironment? environment,
  bool includeParentEnvironment = true,
}) async {
  return shellContext.which(
    command,
    environment: environment,
    includeParentEnvironment: includeParentEnvironment,
  );
}

/// Common shared implementation.
mixin ShellMixin implements ShellCore, ShellCoreSync {
  @override
  Shell cloneWithOptions(ShellOptions options) {
    var shell = context.shell(options: options);
    return shell;
  }

  @override
  String get path => options.workingDirectory ?? '.';
}

/// Default missing implementation.
mixin ShellDefaultMixin implements ShellCore, ShellCoreSync {
  @override
  Future<Shell> shellVarOverride(String name, String? value, {bool? local}) {
    throw UnimplementedError('shellVarOverride');
  }

  @override
  Shell cd(String path) {
    throw UnimplementedError('cd($path)');
  }

  @override
  bool kill([ProcessSignal? signal]) {
    throw UnimplementedError('kill($signal)');
  }

  @override
  Shell popd() {
    throw UnimplementedError('popd()');
  }

  @override
  Shell pushd(String path) {
    throw UnimplementedError('pushd($path)');
  }

  @override
  Future<List<ProcessResult>> run(
    String script, {
    ShellOnProcessCallback? onProcess,
  }) async {
    var results = await runScript(
      script,
      options: ShellCommandRunOptions(onProcess: onProcess),
    );
    return results.processResults;
  }

  /// Run one or multiple plain text command(s).
  ///
  /// Commands can be split by line.
  ///
  /// Commands can be on multiple line if ending with ` ^` or `` \``.
  ///
  /// Returns a list of executed command line results.
  ///
  /// [onProcess] is called for each started process.
  @override
  Future<ShellProcessResults> runScript(
    String script, {
    ShellCommandRunOptions? options,
  }) async {
    var commands = shellScriptSplitLines(script);

    var processResults = <ShellProcessResult>[];
    for (var command in commands) {
      // Display the comments
      if (isLineComment(command)) {
        continue;
      }
      var shellCommand = ShellCommand.parse(command);

      var processResult = await runCommand(shellCommand, options: options);
      processResults.add(processResult);
    }

    var result = ShellProcessResultInternalList.fromList(
      this as Shell,
      processResults,
    );
    return result;
  }

  @override
  Future<ShellProcessResult> runCommand(
    ShellCommand command, {
    ShellCommandRunOptions? options,
  }) {
    throw UnimplementedError('runCommand($command)');
  }

  @override
  ShellProcessResult runCommandSync(ShellCommand command) {
    throw UnimplementedError('runCommandSync($command)');
  }

  @override
  Future<ProcessResult> runExecutableArguments(
    String executable,
    List<String> arguments, {
    ShellOnProcessCallback? onProcess,
  }) async {
    var shellResult = await runCommand(
      ShellCommand(executable, arguments),
      options: ShellCommandRunOptions(onProcess: onProcess),
    );
    return shellResult.processResult;
  }

  @override
  ProcessResult runExecutableArgumentsSync(
    String executable,
    List<String> arguments,
  ) {
    throw UnimplementedError(
      'runExecutableArgumentsSync($executable, $arguments)',
    );
  }

  @override
  List<ProcessResult> runSync(String script) {
    throw UnimplementedError('runSync($script)');
  }

  @override
  Shell cloneWithOptions(ShellOptions options) {
    return context.shell(options: options);
  }

  @override
  ShellContext get context => throw UnimplementedError('context');

  @override
  ShellOptions get options => throw UnimplementedError('options');

  @override
  String get path => options.workingDirectory ?? '.';
}

/// Process result helper
/// Note that in the future (2.0), it might returns ShellProcessResult directly
extension ProcessRunShellExtension on Shell {
  /// Create a [ShellProcessResult] from a [ProcessResult].
  @Deprecated('removed')
  ShellProcessResult shellProcessResult(ProcessResult result) {
    return result.unwrapShellProcessResult();
  }

  @Deprecated('removed, use processResult directly')
  /// Create a [ShellProcessResults] from a list of [ProcessResult].
  ShellProcessResults shellProcessResults(List<ProcessResult> results) {
    return ShellProcessResultInternalList.fromRawList(this, results);
  }
}
