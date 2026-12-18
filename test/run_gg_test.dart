// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'dart:io';

import 'package:gg/gg.dart';
import 'package:gg_is_github/gg_is_github.dart';
import 'package:gg_multi/gg_multi.dart' as gg_multi;
import 'package:http/http.dart' as http;
import 'package:test/test.dart';

import 'fake_windows_developer_mode.dart';
import 'host/in_memory_host.dart';

void main() {
  late Directory dRoot;
  late Directory d0;
  final messages = <String>[];
  final ggLog = messages.add;

  // ...........................................................................
  Future<void> initDartPackages() async {
    await File('${d0.path}/pubspec.yaml').writeAsString('name: dir0');
    await File('${d0.path}/file0.txt').writeAsString('file0');
  }

  // ...........................................................................
  setUp(() async {
    messages.clear();

    dRoot = await Directory.systemTemp.createTemp('gg_test');
    d0 = await Directory('${dRoot.path}/dir0').create();
    await initDartPackages();
  });

  tearDown(() async {
    await dRoot.delete(recursive: true);
  });

  group('main(args)', () {
    group('should runGg', () {
      group('- version', () {
        test('--version prints the gg version', () async {
          await runGg(args: ['--version'], ggLog: ggLog);
          expect(messages, [ggVersion]);
        });

        test('propagates the gg version to gg_multi', () async {
          gg_multi.ggCliVersion = 'outdated';
          await runGg(args: ['--version'], ggLog: ggLog);
          expect(gg_multi.ggCliVersion, ggVersion);
        });
      });

      group('- outdated gg', () {
        WarnOutdatedGg warn({String? latest = '99.0.0', Duration? delay}) =>
            WarnOutdatedGg(
              installed: ggVersion,
              cacheFile: null,
              fetchLatest: () async {
                if (delay != null) await Future<void>.delayed(delay);
                return latest;
              },
            );

        test('names a newer gg after the command', () async {
          await runGg(args: ['--help'], ggLog: ggLog, warnOutdatedGg: warn());
          expect(
            messages.last,
            contains('gg 99.0.0 is available, you have $ggVersion.'),
          );
        });

        test('says nothing when gg is up to date', () async {
          await runGg(
            args: ['--help'],
            ggLog: ggLog,
            warnOutdatedGg: warn(latest: ggVersion),
          );
          expect(messages.join(), isNot(contains('is available')));
        });

        test('does not wait for a slow pub.dev', () async {
          await runGg(
            args: ['--help'],
            ggLog: ggLog,
            warnOutdatedGg: warn(delay: const Duration(seconds: 10)),
          );
          expect(messages.join(), isNot(contains('is available')));
        });

        test('stays out of --version', () async {
          await runGg(
            args: ['--version'],
            ggLog: ggLog,
            warnOutdatedGg: warn(),
          );
          expect(messages, [ggVersion]);
        });
      });

      group('- Windows developer mode', () {
        test('stops gg with exit code 1 when it is disabled', () async {
          fakeWindows(FakeReg.value('0x0'));
          var detected = false;
          final code = await runGg(
            args: ['can', 'commit'],
            ggLog: ggLog,
            detectMode: () {
              detected = true;
              return ProjectMode.unknown;
            },
          );

          expect(code, 1);
          expect(detected, isFalse);
          expect(
            messages.join('\n'),
            contains('gg needs the Windows developer mode'),
          );
        });

        test('runs the command when it is enabled', () async {
          fakeWindows(FakeReg.value('0x1'));
          await runGg(
            args: ['can', 'commit'],
            ggLog: ggLog,
            detectMode: () => ProjectMode.unknown,
          );

          expect(messages.join('\n'), contains('Not a workspace.'));
        });

        test('is not needed for --version', () async {
          fakeWindows(FakeReg.value('0x0'));
          final code = await runGg(args: ['--version'], ggLog: ggLog);

          expect(code, 0);
          expect(messages, [ggVersion]);
        });

        test('is skipped under an installed GgHost', () async {
          final host = InMemoryHost(operatingSystem: 'windows');
          GgHost.install(host.ggHost);
          addTearDown(GgHost.uninstall);
          testIsGitHub = false;
          addTearDown(() => testIsGitHub = null);

          await runGg(
            args: ['can', 'commit'],
            ggLog: ggLog,
            detectMode: () => ProjectMode.unknown,
          );

          expect(host.processCalls, isEmpty);
          expect(messages.join('\n'), contains('Not a workspace.'));
        });
      });

      group('- package:http', () {
        test('is what package:http uses inside runGg under a host', () async {
          http.Client? used;
          final memory = InMemoryHost().ggHost;
          GgHost.install(
            GgHost(
              fileSystem: memory.fileSystem,
              process: memory.process,
              platform: memory.platform,
              console: memory.console,
              http: GgHttpCallbacks(
                send: (m, u, h, b) async => (status: 200, body: ''),
              ),
            ),
          );
          addTearDown(GgHost.uninstall);

          await runGg(
            args: ['can', 'commit'],
            ggLog: (_) {},
            detectMode: () {
              used = http.Client();
              return ProjectMode.unknown;
            },
          );

          expect(used, isA<GgHttpClient>());
        });

        test('leaves package:http alone without host http', () async {
          http.Client? used;
          GgHost.install(InMemoryHost().ggHost);
          addTearDown(GgHost.uninstall);

          await runGg(
            args: ['can', 'commit'],
            ggLog: (_) {},
            detectMode: () {
              used = http.Client();
              return ProjectMode.unknown;
            },
          );

          expect(used, isNot(isA<GgHttpClient>()));
        });
      });

      group('- an embedder exiting', () {
        test('returns the code of a GgExitException', () async {
          // `exit(code)` inside an installed host throws instead of
          // terminating the process, so the embedder stays in control of
          // when its own process ends.
          final code = await runGg(
            args: ['do', 'commit'],
            ggLog: ggLog,
            detectMode: () => throw const GgExitException(42),
          );

          expect(code, 42);
        });
      });

      group('- edge cases', () {
        group('should catch and print errors', () {
          test('- no arguments', () async {
            await runGg(args: [], ggLog: ggLog);
            expect(messages[0], contains('Missing subcommand for'));
          });

          test('- unknown argument', () async {
            await runGg(
              args: [dRoot.path, '--unknown'],
              ggLog: ggLog,
              detectMode: () => ProjectMode.workspace,
            );
            expect(
              messages[0],
              contains('Could not find an option named --unknown'),
            );
          });
        });
      });

      group('- project mode routing', () {
        test('asks to use "gg one" in a standalone project', () async {
          await runGg(
            args: ['can', 'commit'],
            ggLog: ggLog,
            detectMode: () => ProjectMode.single,
          );
          final output = messages.join('\n');
          expect(output, contains('This is a standalone project.'));
          expect(output, contains('gg one can commit'));
        });

        test('prints unexpected errors', () async {
          await runGg(
            args: ['can', 'commit'],
            ggLog: ggLog,
            detectMode: () => throw Exception('unexpected'),
          );
          expect(messages.join('\n'), contains('Exception: unexpected'));
        });

        test('reports helpful error when mode is unknown', () async {
          await runGg(
            args: ['can', 'commit'],
            ggLog: ggLog,
            detectMode: () => ProjectMode.unknown,
          );
          expect(messages.join('\n'), contains('Not a workspace.'));
        });
      });
    });
  });
}
