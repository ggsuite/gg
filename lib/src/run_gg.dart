// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'package:gg_args/gg_args.dart';
import 'package:gg_log/gg_log.dart';
import 'package:gg_multi/gg_multi.dart' as gg_multi;
import 'package:gg_process/gg_process.dart';
import 'package:http/http.dart' as http;

import 'commands/gg.dart';
import 'gg_version.dart';
import 'host/gg_host.dart';
import 'host/gg_http_client.dart';
import 'project_detector.dart';
import 'warn_outdated_gg.dart';
import 'windows_developer_mode.dart';

/// Runs the `gg` command line with [args] and returns the exit code.
///
/// This is the whole of `gg`: `bin/gg.dart` calls it, and so does every
/// embedder — see [GgHost] for running gg somewhere that has no `dart:io`,
/// for example as WebAssembly from Node.
///
/// Errors are reported through [ggLog] rather than thrown, and a non-zero
/// exit code is returned instead of terminating the process, so an embedder
/// stays in control of both.
///
/// On Windows, gg refuses to run without the developer mode, see
/// [checkWindowsDeveloperMode].
///
/// When the installed [GgHost] offers [GgHost.http], every request of
/// `package:http` goes through it, see [GgHttpClient].
///
/// With [warnOutdatedGg] the newest gg is looked up while the command runs,
/// and a newer one is named after it, see [WarnOutdatedGg]. An embedder
/// passes none: it ships its own gg.
Future<int> runGg({
  required List<String> args,
  required GgLog ggLog,
  ProjectMode Function()? detectMode,
  WarnOutdatedGg? warnOutdatedGg,
}) {
  Future<int> run() async {
    final hint = args.contains('--version') ? null : warnOutdatedGg?.hint();
    final code = await _runGg(args: args, ggLog: ggLog, detectMode: detectMode);
    await _logHint(hint, ggLog);
    return code;
  }

  final callbacks = GgHost.installed?.http;
  return callbacks == null
      ? run()
      : http.runWithClient(run, () => GgHttpClient(callbacks));
}

Future<int> _runGg({
  required List<String> args,
  required GgLog ggLog,
  ProjectMode Function()? detectMode,
}) async {
  // gg_multi stamps and checks this version in .gg/.ticket.json markers.
  gg_multi.ggCliVersion = ggVersion;

  ggExitCode = 0;

  if (args.contains('--version')) {
    ggLog(ggVersion);
    return 0;
  }

  try {
    if (!await checkWindowsDeveloperMode(args: args, ggLog: ggLog)) {
      return 1;
    }

    final checked = checkArgsForProjectMode(
      args,
      detectMode ?? ProjectDetector.detect,
    );
    await GgCommandRunner(
      ggLog: ggLog,
      command: Gg(ggLog: ggLog),
    ).run(args: checked);
  } on GgExitException catch (e) {
    return e.code;
  } on StateError catch (e) {
    ggLog(e.message);
  } catch (e) {
    ggLog(e.toString());
  }

  return ggExitCode;
}

/// Logs the outcome of [hint], waiting [WarnOutdatedGg.timeout] at most: a
/// slow pub.dev must not hold the command up.
Future<void> _logHint(Future<String?>? hint, GgLog ggLog) async {
  final text = await hint?.timeout(
    WarnOutdatedGg.timeout,
    onTimeout: () => null,
  );
  if (text != null) {
    ggLog('\n$text');
  }
}
