// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'dart:convert';
import 'dart:io';

import 'package:gg_console_colors/gg_console_colors.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:pub_semver/pub_semver.dart';

/// Answers the newest gg version on pub.dev, or null when it is unknown.
typedef FetchLatestGg = Future<String?> Function();

// #############################################################################
/// Tells when a newer gg is on pub.dev than the one running.
///
/// pub.dev is asked at most once per [cacheDuration]; the answer is kept in
/// the cache file. The check never fails and never blocks: without network,
/// without home folder or with an unexpected answer it stays silent.
class WarnOutdatedGg {
  /// Constructor.
  ///
  /// - [installed] the version of the gg that runs
  /// - `cacheFile` keeps the newest version, `null` keeps nothing
  /// - [fetchLatest] asks pub.dev, by default [fetchLatestFromPubDev]
  /// - [now] the current time, for tests
  WarnOutdatedGg({
    required this.installed,
    required this._cacheFile,
    FetchLatestGg? fetchLatest,
    DateTime Function()? now,
  }) : _fetchLatest = fetchLatest ?? fetchLatestFromPubDev,
       _now = now ?? DateTime.now;

  /// The check for the gg of version [installed], with the cache below the
  /// home folder of [environment] — or none, when the environment turns it
  /// off: `GG_NO_UPDATE_CHECK` is set, or `CI` is, where nobody reads it.
  static WarnOutdatedGg? standard({
    required String installed,
    required Map<String, String> environment,
  }) {
    if (environment.containsKey('GG_NO_UPDATE_CHECK') ||
        environment.containsKey('CI')) {
      return null;
    }
    return WarnOutdatedGg(
      installed: installed,
      cacheFile: defaultCacheFile(environment),
    );
  }

  /// The version of the gg that runs.
  final String installed;

  /// How long a looked up newest version stays valid.
  static const Duration cacheDuration = Duration(days: 1);

  /// How long pub.dev may take to answer.
  static const Duration timeout = Duration(seconds: 3);

  /// The command that installs the newest gg.
  static const String updateCommand = 'dart pub global activate gg';

  /// The cache file below the home folder named by [environment], or null
  /// when it names none.
  static File? defaultCacheFile(Map<String, String> environment) {
    final home = environment['HOME'] ?? environment['USERPROFILE'];
    if (home == null) return null;
    return File(p.join(home, '.gg', 'gg_latest.json'));
  }

  /// Asks the pub.dev API for the newest version of gg; null when it does
  /// not answer within [timeout] or answers something unexpected. [get]
  /// replaces the request in tests.
  static Future<String?> fetchLatestFromPubDev({
    Future<http.Response> Function(Uri url) get = http.get,
  }) async {
    try {
      final response = await get(Uri.parse('https://pub.dev/api/packages/gg'))
          .timeout(timeout);
      if (response.statusCode != 200) return null;
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      final latest = json['latest'] as Map<String, dynamic>;
      return latest['version'] as String;
    } on Object {
      return null;
    }
  }

  /// The hint for [installed] when [latest] is newer, else null. A
  /// prerelease never counts as newer, and neither does anything that is no
  /// version.
  static String? hintFor({required String installed, required String latest}) {
    try {
      final newest = Version.parse(latest);
      if (newest.isPreRelease || newest <= Version.parse(installed)) {
        return null;
      }
    } on FormatException {
      return null;
    }
    return cWarn('gg $latest is available, you have $installed. ') +
        cAction('Update with ') +
        cCmd(updateCommand);
  }

  // ...........................................................................
  /// The hint to show, or null when gg is up to date or the newest version
  /// is unknown.
  Future<String?> hint() async {
    try {
      final latest = _readCache() ?? await _lookUp();
      return latest == null
          ? null
          : hintFor(installed: installed, latest: latest);
    } on Object {
      return null;
    }
  }

  // ######################
  // Private
  // ######################

  final File? _cacheFile;
  final FetchLatestGg _fetchLatest;
  final DateTime Function() _now;

  // ...........................................................................
  Future<String?> _lookUp() async {
    final latest = await _fetchLatest();
    if (latest != null) _writeCache(latest);
    return latest;
  }

  // ...........................................................................
  String? _readCache() {
    try {
      final json =
          jsonDecode(_cacheFile!.readAsStringSync()) as Map<String, dynamic>;
      final checkedAt = DateTime.parse(json['checkedAt'] as String);
      if (_now().difference(checkedAt) > cacheDuration) return null;
      return json['version'] as String;
    } on Object {
      return null;
    }
  }

  // ...........................................................................
  void _writeCache(String version) {
    final file = _cacheFile;
    if (file == null) return;
    try {
      file.parent.createSync(recursive: true);
      file.writeAsStringSync(
        jsonEncode({
          'checkedAt': _now().toUtc().toIso8601String(),
          'version': version,
        }),
      );
    } on Object {
      // A cache that cannot be written only costs another lookup.
    }
  }
}
