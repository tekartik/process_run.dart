@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart';
import 'package:process_run/process_run.dart';
import 'package:process_run/src/common/import.dart';
import 'package:process_run/src/dartbin_impl.dart';
import 'package:test/test.dart';

import 'process_run_test_common.dart';

var echo =
    '$resolvedDartExecutable run ${shellArgument(join("example", "echo.dart"))}';

void main() {
  group('echo', () {
    test('run echo', () async {
      await run('$echo --stdout test');
    });
    Future runCheck(
      Object? Function(ProcessResult result) check,
      String executable,
      List<String> arguments, {
      String? workingDirectory,
      Map<String, String>? environment,
      bool includeParentEnvironment = true,
      bool runInShell = false,
      Encoding? stdoutEncoding = systemEncoding,
      Encoding? stderrEncoding = systemEncoding,
      StreamSink<List<int>>? stdout,
    }) async {
      // Process.run on purpose: compared with runExecutableArguments.
      var result = await Process.run(
        executable,
        arguments,
        workingDirectory: workingDirectory,
        environment: environment,
        includeParentEnvironment: includeParentEnvironment,
        runInShell: runInShell,
        stdoutEncoding: stdoutEncoding,
        stderrEncoding: stderrEncoding,
      );
      check(result);
      result = await runExecutableArguments(
        executable,
        arguments,
        workingDirectory: workingDirectory,
        environment: environment,
        includeParentEnvironment: includeParentEnvironment,
        runInShell: runInShell,
        stdoutEncoding: stdoutEncoding,
        stderrEncoding: stderrEncoding,
        stdout: stdout,
      );
      check(result);
      result = runExecutableArgumentsSync(
        executable,
        arguments,
        workingDirectory: workingDirectory,
        environment: environment,
        includeParentEnvironment: includeParentEnvironment,
        runInShell: runInShell,
        stdoutEncoding: stdoutEncoding,
        stderrEncoding: stderrEncoding,
        stdout: stdout,
      );
      check(result);
    }

    test('stdout', () async {
      void checkOut(ProcessResult result) {
        expect(result.stderr, '');
        expect(result.stdout, 'out');
        expect(result.pid, isNotNull);
        expect(result.exitCode, 0);
      }

      void checkOutWriteLine(ProcessResult result) {
        expect(result.stderr, '');
        expect(result.stdout, 'out\n');
        expect(result.pid, isNotNull);
        expect(result.exitCode, 0);
      }

      void checkEmpty(ProcessResult result) {
        expect(result.stderr, '');
        expect(result.stdout, '');
        expect(result.pid, isNotNull);
        expect(result.exitCode, 0);
      }

      await runCheck(checkOut, dartExecutable!, [
        echoScriptPath,
        '--stdout',
        'out',
      ]);
      await runCheck(checkEmpty, dartExecutable!, [echoScriptPath]);
      await runCheck(checkOutWriteLine, dartExecutable!, [
        echoScriptPath,
        '--stdout',
        'out',
        '--write-line',
      ]);
    });

    test('stdout_bin', () async {
      void check123(ProcessResult result) {
        expect(result.stderr, '');
        expect(result.stdout, [1, 2, 3]);
        expect(result.pid, isNotNull);
        expect(result.exitCode, 0);
      }

      void checkEmpty(ProcessResult result) {
        expect(result.stderr, '');
        expect(result.stdout, <int>[]);
        expect(result.pid, isNotNull);
        expect(result.exitCode, 0);
      }

      await runCheck(check123, dartExecutable!, [
        echoScriptPath,
        '--stdout-hex',
        '010203',
      ], stdoutEncoding: null);
      await runCheck(checkEmpty, dartExecutable!, [
        echoScriptPath,
      ], stdoutEncoding: null);
    });

    group('stdout_env', () {
      test('var', () async {
        var result = await runExecutableArguments(dartExecutable!, [
          echoScriptPath,
          '--stdout-env',
          'PATH',
        ]);
        //devPrint(result.stdout.toString());
        expect(result.stdout.toString().trim(), isNotEmpty);

        result = await runExecutableArguments(dartExecutable!, [
          echoScriptPath,
          '--stdout-env',
          '__dummy_that_will_never_exists__',
        ]);
        //devPrint(result.stdout.toString());
        expect(result.stdout.toString().trim(), isEmpty);

        result = await runExecutableArguments(
          dartExecutable!,
          [echoScriptPath, '--stdout-env', '__CUSTOM'],
          environment: <String, String>{'__CUSTOM': '12345'},
        );
        expect(result.stdout.toString().trim(), '12345');
      });
    });

    test('stderr', () async {
      void checkErr(ProcessResult result) {
        expect(result.stdout, '');
        expect(result.stderr, 'err');
        expect(result.pid, isNotNull);
        expect(result.exitCode, 0);
      }

      void checkErrWriteLine(ProcessResult result) {
        expect(result.stderr, 'err\n');
        expect(result.stdout, '');
        expect(result.pid, isNotNull);
        expect(result.exitCode, 0);
      }

      void checkEmpty(ProcessResult result) {
        expect(result.stderr, '');
        expect(result.stdout, '');
        expect(result.pid, isNotNull);
        expect(result.exitCode, 0);
      }

      await runCheck(checkErr, dartExecutable!, [
        echoScriptPath,
        '--stderr',
        'err',
      ]);
      await runCheck(checkErrWriteLine, dartExecutable!, [
        echoScriptPath,
        '--stderr',
        'err',
        '--write-line',
      ]);
      await runCheck(checkEmpty, dartExecutable!, [echoScriptPath]);
    });

    test('stdin', () async {
      final inCtrl = StreamController<List<int>>();
      final processResultFuture = runExecutableArguments(dartExecutable!, [
        echoScriptPath,
        '--stdin',
      ], stdin: inCtrl.stream);
      inCtrl.add('in'.codeUnits);
      await inCtrl.close();
      final result = await processResultFuture;

      expect(result.stdout, 'in');
      expect(result.stderr, '');
      expect(result.pid, isNotNull);
      expect(result.exitCode, 0);
    });

    test('stderr_bin', () async {
      void check123(ProcessResult result) {
        expect(result.stdout, '');
        expect(result.stderr, [1, 2, 3]);
        expect(result.pid, isNotNull);
        expect(result.exitCode, 0);
      }

      void checkEmpty(ProcessResult result) {
        expect(result.stdout, '');
        expect(result.stderr, <int>[]);
        expect(result.pid, isNotNull);
        expect(result.exitCode, 0);
      }

      await runCheck(check123, dartExecutable!, [
        echoScriptPath,
        '--stderr-hex',
        '010203',
      ], stderrEncoding: null);
      await runCheck(checkEmpty, dartExecutable!, [
        echoScriptPath,
      ], stderrEncoding: null);
    });

    test('exitCode', () async {
      void check123(ProcessResult result) {
        expect(result.stdout, '');
        expect(result.stderr, '');
        expect(result.pid, isNotNull);
        expect(result.exitCode, 123);
      }

      void check0(ProcessResult result) {
        expect(result.stdout, '');
        expect(result.stderr, '');
        expect(result.pid, isNotNull);
        expect(result.exitCode, 0);
      }

      await runCheck(check123, dartExecutable!, [
        echoScriptPath,
        '--exit-code',
        '123',
      ]);
      await runCheck(check0, dartExecutable!, [echoScriptPath]);
    });

    test('crash', () async {
      void check(ProcessResult result) {
        expect(result.stdout, '');
        expect(result.stderr, isNotEmpty);
        expect(result.pid, isNotNull);
        expect(result.exitCode, 255);
      }

      await runCheck(check, dartExecutable!, [
        echoScriptPath,
        '--exit-code',
        'crash',
      ]);
    });
    // Each runCheck starts `dart example/echo.dart` 3 times, up to 9 starts
    // in a test: over the default 30s on a slow machine (8s a start).
  }, timeout: const Timeout.factor(4));
}
