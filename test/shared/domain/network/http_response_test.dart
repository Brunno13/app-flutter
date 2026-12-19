import 'dart:convert';

import 'package:app_flutter/shared/domain/network/http_response.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  HttpResponse response({
    int statusCode = 200,
    Map<String, List<String>> headers = const {},
    List<int> body = const [],
  }) => HttpResponse(statusCode: statusCode, headers: headers, bodyBytes: body);

  test('looks headers up case-insensitively and returns the first value', () {
    final result = response(
      headers: const {
        'Content-Type': ['application/json'],
        'X-Empty': [],
        'X-Multi': ['first', 'second'],
      },
    );

    expect(result.header('content-type'), 'application/json');
    expect(result.header('CONTENT-TYPE'), 'application/json');
    expect(result.header('x-multi'), 'first');
    expect(result.header('x-empty'), isNull);
    expect(result.header('x-missing'), isNull);
  });

  test('decodes a UTF-8 body and rejects invalid UTF-8', () {
    final result = response(body: utf8.encode('olá, mundo'));
    expect(result.bodyUtf8(), 'olá, mundo');

    final invalid = response(body: const [0xFF, 0xFE, 0x00]);
    expect(invalid.bodyUtf8, throwsFormatException);
  });

  test('keeps the body out of toString', () {
    final result = response(
      body: utf8.encode('super-secret-body'),
      headers: const {
        'Authorization': ['Bearer super-secret-header'],
      },
    );

    final text = result.toString();
    expect(text, contains('200'));
    expect(text, isNot(contains('super-secret-body')));
    expect(text, isNot(contains('super-secret-header')));
  });
}
