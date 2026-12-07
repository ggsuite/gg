// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'dart:convert';

import 'package:http/http.dart' as http;

import 'gg_host_callbacks.dart';

// #############################################################################
/// A `package:http` client that sends every request through
/// [GgHttpCallbacks] of a host.
///
/// [runGg] installs it with `http.runWithClient` when the installed host
/// offers [GgHttpCallbacks], so `http.get` and `http.Client()` reach the
/// network of the host.
class GgHttpClient extends http.BaseClient {
  /// Constructor
  GgHttpClient(this._callbacks);

  final GgHttpCallbacks _callbacks;

  // ...........................................................................
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final bytes = await request.finalize().toBytes();
    final answer = await _callbacks.send(
      request.method,
      '${request.url}',
      request.headers,
      bytes.isEmpty ? null : utf8.decode(bytes),
    );
    return http.StreamedResponse(
      Stream.value(utf8.encode(answer.body)),
      answer.status,
      request: request,
      headers: {'content-type': 'text/plain; charset=utf-8'},
    );
  }
}
