// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'dart:convert';
import 'dart:io';

import 'package:gg/gg.dart';
import 'package:gg_console_colors/gg_console_colors.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

void main() {
  late Directory tmp;
  late File cacheFile;
  late int fetches;
  late String? latest;
  var now = DateTime.utc(2026, 12, 18, 10);

  Future<String?> fetchLatest() async {
    fetches++;
    return latest;
  }

  WarnOutdatedGg check({String installed = '17.10.0', File? cache}) =>
      WarnOutdatedGg(
        installed: installed,
        cacheFile: cache ?? cacheFile,
        fetchLatest: fetchLatest,
        now: () => now,
      );

  setUp(() {
    tmp = Directory.systemTemp.createTempSync('warn_outdated_gg_');
    cacheFile = File(p.join(tmp.path, '.gg', 'gg_latest.json'));
    fetches = 0;
    latest = '17.11.0';
    now = DateTime.utc(2026, 12, 18, 10);
  });

  tearDown(() => tmp.deleteSync(recursive: true));

  group('WarnOutdatedGg', () {
    group('hint()', () {
      test('names a newer version and the update command', () async {
        expect(
          rmConsoleColors((await check().hint())!),
          'gg 17.11.0 is available, you have 17.10.0. '
          'Update with dart pub global activate gg',
        );
      });

      test('is null when gg is up to date', () async {
        latest = '17.10.0';
        expect(await check().hint(), isNull);
      });

      test('is null when the newest version is unknown', () async {
        latest = null;
        expect(await check().hint(), isNull);
        expect(cacheFile.existsSync(), isFalse);
      });

      test('asks pub.dev once a day and keeps the answer', () async {
        await check().hint();
        expect(fetches, 1);
        expect(jsonDecode(cacheFile.readAsStringSync()), {
          'checkedAt': '2026-12-18T10:00:00.000Z',
          'version': '17.11.0',
        });

        now = now.add(const Duration(hours: 23));
        latest = '18.0.0';
        expect(rmConsoleColors((await check().hint())!), contains('17.11.0'));
        expect(fetches, 1);

        now = now.add(const Duration(hours: 2));
        expect(rmConsoleColors((await check().hint())!), contains('18.0.0'));
        expect(fetches, 2);
      });

      test('asks again when the cache cannot be read', () async {
        cacheFile.parent.createSync(recursive: true);
        cacheFile.writeAsStringSync('no json');

        expect(await check().hint(), isNotNull);
        expect(fetches, 1);
      });

      test('works without a cache file', () async {
        final warn = WarnOutdatedGg(
          installed: '17.10.0',
          cacheFile: null,
          fetchLatest: fetchLatest,
        );
        expect(await warn.hint(), isNotNull);
        expect(await warn.hint(), isNotNull);
        expect(fetches, 2);
      });

      test('ignores a cache it cannot write', () async {
        // The cache folder is a file.
        File(p.join(tmp.path, 'blocked')).writeAsStringSync('');
        final cache = File(p.join(tmp.path, 'blocked', 'gg_latest.json'));

        expect(await check(cache: cache).hint(), isNotNull);
      });

      test('is null when the lookup throws', () async {
        final warn = WarnOutdatedGg(
          installed: '17.10.0',
          cacheFile: cacheFile,
          fetchLatest: () async => throw Exception('offline'),
        );
        expect(await warn.hint(), isNull);
      });
    });

    group('hintFor()', () {
      test('ignores a prerelease and what is no version', () {
        expect(
          WarnOutdatedGg.hintFor(installed: '17.10.0', latest: '18.0.0-dev'),
          isNull,
        );
        expect(
          WarnOutdatedGg.hintFor(installed: '17.10.0', latest: 'latest'),
          isNull,
        );
        expect(
          WarnOutdatedGg.hintFor(installed: '17.10.0', latest: '17.9.9'),
          isNull,
        );
      });
    });

    group('standard()', () {
      test('keeps the cache below the home folder', () {
        final warn = WarnOutdatedGg.standard(
          installed: '1.0.0',
          environment: {'HOME': tmp.path},
        );
        expect(warn!.installed, '1.0.0');
        expect(
          WarnOutdatedGg.defaultCacheFile({'USERPROFILE': tmp.path})!.path,
          p.join(tmp.path, '.gg', 'gg_latest.json'),
        );
        expect(WarnOutdatedGg.defaultCacheFile({}), isNull);
      });

      test('is off with GG_NO_UPDATE_CHECK or on CI', () {
        expect(
          WarnOutdatedGg.standard(
            installed: '1.0.0',
            environment: {'GG_NO_UPDATE_CHECK': '1'},
          ),
          isNull,
        );
        expect(
          WarnOutdatedGg.standard(
            installed: '1.0.0',
            environment: {'CI': 'true'},
          ),
          isNull,
        );
      });
    });

    group('fetchLatestFromPubDev()', () {
      Future<String?> fetch(http.Response response) =>
          WarnOutdatedGg.fetchLatestFromPubDev(
            get: (url) async {
              expect(url.toString(), 'https://pub.dev/api/packages/gg');
              return response;
            },
          );

      test('reads the latest version', () async {
        expect(
          await fetch(
            http.Response(
              jsonEncode({
                'latest': {'version': '17.11.0'},
              }),
              200,
            ),
          ),
          '17.11.0',
        );
      });

      test('is null for another status or an unexpected answer', () async {
        expect(await fetch(http.Response('', 500)), isNull);
        expect(await fetch(http.Response('{}', 200)), isNull);
      });
    });
  });
}
