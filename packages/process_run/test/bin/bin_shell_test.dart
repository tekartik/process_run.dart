@TestOn('vm')
library;

import 'package:path/path.dart' show absolute, join, normalize;
import 'package:process_run/shell.dart';
import 'package:process_run/src/bin/shell/env_file_content.dart';
import 'package:process_run/src/bin/shell/import.dart';
import 'package:process_run/src/common/constant.dart';
import 'package:process_run/src/user_config.dart'
    show EnvFileConfig, loadFromMap;
// ignore: import_of_legacy_library_into_null_safe
import 'package:pub_semver/pub_semver.dart';
import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

var shell = Shell(
  environment: ShellEnvironment()..aliases['ds'] = 'dart run bin/shell.dart',
  verbose: false,
);

var safeLocalEnvFile = '.dart_tool/process_run/test/test_local_env3_safe.yaml';

var safeShellEnvironment = ShellEnvironment()
  ..aliases['ds'] = 'dart run bin/shell.dart'
  ..vars[userEnvFilePathEnvKey] = 'test/data/test_user_env3_safe.yaml';

Shell get safeShell => Shell(environment: safeShellEnvironment, verbose: false);

/// User env file defining `tk_test_echo` and `tk_test_nested` aliases.
var aliasShellEnvironment = ShellEnvironment()
  ..aliases['ds'] = 'dart run bin/shell.dart'
  ..vars[userEnvFilePathEnvKey] = 'test/data/test_user_env4_alias.yaml';

Shell get aliasShell =>
    Shell(environment: aliasShellEnvironment, verbose: false);

void main() {
  group('bin_shell', () {
    test('bin/ds.dart', () async {
      // `dart run process_run:ds`, same as bin/shell.dart
      var output = (await shell.run(
        'dart run bin/ds.dart --version',
      )).outText.trim();
      expect(Version.parse(output), shellBinVersion);
    });
    test('version', () async {
      var output = (await shell.run('ds --version')).outText.trim();
      await shell.run('ds env edit -h');
      expect(Version.parse(output), shellBinVersion);
    });

    test('help', () async {
      var outLines = (await shell.run('ds --help')).outLines;
      expect(outLines.length, greaterThan(17), reason: '$outLines');
    });
    group('run', () {
      test('run', () async {
        await shell.run('ds run --help');
        await shell.run('ds run echo Hello World');
      });
      test('run alias', () async {
        // Alias only
        expect(
          (await aliasShell.run('ds run tk_test_echo')).outLines,
          contains('tk_hello'),
        );
        // Alias with extra arguments
        expect(
          (await aliasShell.run('ds run tk_test_echo world')).outLines,
          contains('tk_hello world'),
        );
        // Single argument form
        expect(
          (await aliasShell.run("ds run 'tk_test_echo world'")).outLines,
          contains('tk_hello world'),
        );
      });
      test('run nested alias', () async {
        expect(
          (await aliasShell.run('ds run tk_test_nested world')).outLines,
          contains('tk_hello nested world'),
        );
      });
    });

    group('env', () {
      test('info', () async {
        await shell.run('ds env -u -i');
        await shell.run('ds env -l -i');
      });
      test('delete', () async {
        shellEnvironment = safeShellEnvironment;
        try {
          // user file defines the local one!
          var file = File(safeLocalEnvFile);
          if (file.existsSync()) {
            await file.delete(recursive: true);
          }
          expect(file.existsSync(), isFalse);
          // Create it by adding an alias (safest modif)
          await safeShell.run('ds env alias set TEST_ALIAS test command');
          expect(file.existsSync(), isTrue);
          await safeShell.run('ds env delete --force');
          expect(file.existsSync(), isFalse);
        } finally {
          shellEnvironment = null;
        }
      });
      group('path', () {
        test('prepend', () async {
          await shell.run('ds env path prepend dummy1');
          await shell.run('ds env path dump');
        });

        test('set/get/delete', () async {
          var uniqueName = 'e1ccfaef-d320-4af6-a157-6f006dd7b6e0';
          await shell.run('ds env path prepend $uniqueName');
          var text = (await shell.run('ds env path get $uniqueName')).outText;
          expect(text, contains(uniqueName));
          await shell.run('ds env path delete $uniqueName');
          text = (await shell.run('ds env path get $uniqueName')).outText;
          expect(text, isNot(contains('dummy1')));
        });
      });

      group('var', () {
        test('var set/get/delete', () async {
          await safeShell.run('ds env var set TEST_VALUE dummy1');
          var text = (await safeShell.run('ds env var get TEST_VALUE')).outText;
          expect(text, contains('dummy1'));
          await safeShell.run('ds env var delete TEST_VALUE');
          text = (await safeShell.run('ds env var get TEST_VALUE')).outText;
          expect(text, isNot(contains('dummy1')));
        });
        test('verbose set/delete does not print the environment', () async {
          var secret = 'process_run_test_secret_7d3f';
          var verboseShell = Shell(
            environment: ShellEnvironment(environment: safeShellEnvironment)
              ..vars['PROCESS_RUN_TEST_SECRET'] = secret,
            verbose: false,
          );
          var text = (await verboseShell.run(
            'ds -v env var set TEST_VALUE dummy1',
          )).outText;
          expect(text, contains('TEST_VALUE'));
          expect(text, isNot(contains(secret)));
          text = (await verboseShell.run(
            'ds -v env var delete TEST_VALUE',
          )).outText;
          expect(text, contains('TEST_VALUE'));
          expect(text, isNot(contains(secret)));
        });
        test('dump', () async {
          await shell.run('ds env var dump');
        });
      });
      group('alias', () {
        test('alias', () async {
          await shell.run('ds env alias set TEST_ALIAS test command');
          await shell.run('ds env alias dump');
        });

        test('set/get/delete', () async {
          await shell.run('ds env alias set TEST_ALIAS dummy1');
          var text = (await shell.run('ds env alias get TEST_ALIAS')).outText;
          expect(text, contains('dummy1'));
          await shell.run('ds env alias delete TEST_ALIAS');
          text = (await shell.run('ds env alias get TEST_ALIAS')).outText;
          expect(text, isNot(contains('dummy1')));
        });
      });
    });
    group('file_content', () {
      test('addAlias', () async {
        var fileContent = EnvFileContent('dummy')..lines = [];
        expect(fileContent.addAlias('a1', 'v1'), true);
        expect(fileContent.lines, ['alias:', '  a1: v1']);
        expect(
          true,
          fileContent.addAlias('a1', 'v1'),
        ); // yes even if not changed, we don't know
        expect(fileContent.lines, ['alias:', '  a1: v1']);
        fileContent.deleteAlias('a1');
        expect(fileContent.lines, ['alias:']);
        fileContent.addAlias('a1', 'v1');
        fileContent.addAlias('a2', 'v2');
        expect(fileContent.lines, ['alias:', '  a2: v2', '  a1: v1']);
        expect(fileContent.deleteAlias('a1'), true);
        expect(fileContent.lines, ['alias:', '  a2: v2']);
        expect(fileContent.deleteAlias('a1'), false);
        expect(fileContent.lines, ['alias:', '  a2: v2']);
      });
      test('addVar yaml quoting', () {
        var fileContent = EnvFileContent('dummy')..lines = [];
        fileContent.addVar('V1', 'plain value');
        fileContent.addVar('V2', 'a: b');
        fileContent.addVar('V3', '123');
        // Quoted only when needed
        expect(fileContent.lines, [
          'var:',
          '  V3: "123"',
          '  V2: "a: b"',
          '  V1: plain value',
        ]);
        var config = loadFromMap(
          loadYaml(fileContent.lines!.join('\n')) as Map,
        );
        expect(config.vars, {'V1': 'plain value', 'V2': 'a: b', 'V3': '123'});
      });
      test('addPath', () {
        var fileContent = EnvFileContent('dummy')..lines = [];
        fileContent.prependPaths(['a1', 'b1']);
        expect(fileContent.lines, ['path:', '  - a1', '  - b1']);
        fileContent.prependPaths(['a1', 'b1']);
        expect(fileContent.lines, ['path:', '  - a1', '  - b1']);
        fileContent.prependPaths(['c1']);
        expect(fileContent.lines, ['path:', '  - c1', '  - a1', '  - b1']);
        expect(fileContent.deletePaths(['b1', 'c1']), true);
        expect(fileContent.lines, ['path:', '  - a1']);
        expect(fileContent.deletePaths(['b1', 'c1']), false);
      });
      test('inline values', () {
        EnvFileConfig load(EnvFileContent fileContent) =>
            loadFromMap(loadYaml(fileContent.lines!.join('\n')) as Map);
        // `path: ~/bin`, as documented, read back as one path
        // `~/bin - /opt/x` once a path was prepended.
        var fileContent = EnvFileContent('dummy')..lines = ['path: /opt/a'];
        fileContent.prependPaths(['/opt/x']);
        expect(load(fileContent).paths, ['/opt/x', '/opt/a']);
        expect(fileContent.deletePaths(['/opt/a']), true);
        expect(load(fileContent).paths, ['/opt/x']);

        fileContent = EnvFileContent('dummy')..lines = ['path: [/opt/a, b]'];
        fileContent.prependPaths(['/opt/x']);
        expect(load(fileContent).paths, ['/opt/x', '/opt/a', 'b']);

        // A flow map made the whole file unreadable.
        fileContent = EnvFileContent('dummy')
          ..lines = ['path:', '  - /opt/a', 'var: {A: b, N: 007}'];
        fileContent.addVar('B', 'c');
        var config = load(fileContent);
        expect(config.paths, ['/opt/a']);
        expect(config.vars, {'A': 'b', 'N': '007', 'B': 'c'});
        expect(fileContent.deleteVar('A'), true);
        expect(load(fileContent).vars, {'N': '007', 'B': 'c'});

        fileContent = EnvFileContent('dummy')..lines = ['alias: {ll: ls -l}'];
        fileContent.addAlias('la', 'ls -a');
        expect(load(fileContent).aliases, {'la': 'ls -a', 'll': 'ls -l'});
      });
    });
    group('remote run', () {
      // `dart run process_run:ds@<descriptor>` (Dart 3.10+), here from this
      // package: a remote run compiles the `ds` executable of the pubspec (an
      // AOT bundle, like `dart install`), not `bin/ds.dart` by its script
      // name.
      late Directory tempDir;
      late Shell remoteShell;
      // Single quoted yaml keeps the backslashes of a windows path.
      final descriptor = "process_run:ds@{path: '${normalize(absolute('.'))}'}";

      setUpAll(() async {
        tempDir = await Directory.systemTemp.createTemp(
          'process_run_remote_run_',
        );
        // The bundle goes to <DART_DATA_HOME>/install/app-bundles, not in the
        // user one.
        remoteShell = Shell(
          environment: ShellEnvironment()
            ..vars['DART_DATA_HOME'] = join(tempDir.path, 'dart_data_home'),
          verbose: false,
        );
      });
      tearDownAll(() async {
        try {
          await tempDir.delete(recursive: true);
        } catch (_) {}
      });

      Future<ProcessResult> ds(List<String> arguments) => remoteShell
          .runExecutableArguments('dart', ['run', descriptor, ...arguments]);

      test('version', () async {
        // The first run builds the bundle (`Generated: ...` before the
        // output).
        var result = await ds(['--version']);
        expect(Version.parse(result.outLines.last.trim()), shellBinVersion);
      }, timeout: const Timeout(Duration(minutes: 5)));
      test('run', () async {
        // Runs from the bundle: dart is found in the path, not as the
        // current executable.
        var result = await ds(['run', 'dart', '--version']);
        expect(result.outText, contains('Dart SDK version'));
      }, timeout: const Timeout(Duration(minutes: 5)));
    });
  });
}
