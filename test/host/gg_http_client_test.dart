// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'package:gg/gg.dart';
import 'package:test/test.dart';

void main() {
  group('GgHttpClient', () {
    final sent = <String>[];

    GgHttpClient client() => GgHttpClient(
      GgHttpCallbacks(
        send: (method, url, headers, body) async {
          sent.add('$method $url ${headers['accept']} $body');
          return (status: 201, body: 'ä');
        },
      ),
    );

    setUp(sent.clear);

    test('sends a request with its body through the callbacks', () async {
      final answer = await client().post(
        Uri.parse('https://x/a'),
        headers: {'Accept': 'application/json'},
        body: '{"ä":1}',
      );

      expect(answer.statusCode, 201);
      expect(answer.body, 'ä');
      expect(sent, ['POST https://x/a application/json {"ä":1}']);
    });

    test('sends no body for a request without one', () async {
      await client().get(Uri.parse('https://x/b'));
      expect(sent, ['GET https://x/b null null']);
    });
  });
}
