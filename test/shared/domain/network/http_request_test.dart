import 'package:app_flutter/shared/domain/network/cancellation_token.dart';
import 'package:app_flutter/shared/domain/network/http_request.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('keeps the given method, path, maps, body and token', () {
    final token = CancellationToken();
    final request = HttpRequest(
      method: HttpMethod.post,
      path: '/notes',
      queryParameters: const {'page': '2'},
      headers: const {'x-test': 'value'},
      body: '{"title":"note"}',
      timeout: const Duration(seconds: 5),
      cancelToken: token,
    );

    expect(request.method, HttpMethod.post);
    expect(request.path, '/notes');
    expect(request.queryParameters, {'page': '2'});
    expect(request.headers, {'x-test': 'value'});
    expect(request.body, '{"title":"note"}');
    expect(request.timeout, const Duration(seconds: 5));
    expect(request.cancelToken, same(token));
  });

  test('defaults query, headers, body, timeout and token', () {
    final request = HttpRequest(method: HttpMethod.get, path: '/');

    expect(request.queryParameters, isEmpty);
    expect(request.headers, isEmpty);
    expect(request.body, isNull);
    expect(request.timeout, isNull);
    expect(request.cancelToken, isNull);
  });

  test('redacts query and header values in toString', () {
    final request = HttpRequest(
      method: HttpMethod.get,
      path: '/notes',
      queryParameters: const {'token': 'super-secret-query'},
      headers: const {'Authorization': 'Bearer super-secret-header'},
    );

    final text = request.toString();
    expect(text, contains('get'));
    expect(text, contains('***'));
    expect(text, isNot(contains('super-secret-query')));
    expect(text, isNot(contains('super-secret-header')));
    expect(text, isNot(contains('Bearer')));
  });

  test('omits sensitive paths from exceptions and diagnostics', () {
    const marker = 'private-marker';
    expect(
      () => HttpRequest(method: HttpMethod.get, path: '/notes?token=$marker'),
      throwsA(
        isA<ArgumentError>().having(
          (error) => error.toString(),
          'message',
          isNot(contains(marker)),
        ),
      ),
    );
    final request = HttpRequest(method: HttpMethod.get, path: '/notes/$marker');
    expect(request.toString(), isNot(contains(marker)));
  });

  test('rejects paths that could escape the configured prefix', () {
    for (final path in [
      '/../other',
      '/a/./b',
      '/a/..',
      '/%2e%2E/other',
      '/.%2e/other',
      r'/..\other',
      '/a%2fb',
      '/a%5Cb',
      '/%252e%252e/other',
    ]) {
      expect(
        () => HttpRequest(method: HttpMethod.get, path: path),
        throwsArgumentError,
        reason: path,
      );
    }
  });

  test('rejects unsafe paths before any request can be sent', () {
    for (final path in [
      '',
      'notes',
      '//evil.example.com/notes',
      'https://evil.example.com/notes',
      '/nested://scheme',
      '/notes?token=abc',
      '/notes#section',
    ]) {
      expect(
        () => HttpRequest(method: HttpMethod.get, path: path),
        throwsArgumentError,
        reason: 'path "$path" must be rejected',
      );
    }
  });

  test('rejects a non-positive timeout', () {
    expect(
      () => HttpRequest(
        method: HttpMethod.get,
        path: '/notes',
        timeout: Duration.zero,
      ),
      throwsArgumentError,
    );
  });

  test('exposes unmodifiable maps', () {
    final request = HttpRequest(
      method: HttpMethod.get,
      path: '/notes',
      queryParameters: {'page': '2'},
      headers: {'x-test': 'value'},
    );

    expect(() => request.queryParameters['page'] = '3', throwsUnsupportedError);
    expect(() => request.headers['x-test'] = 'other', throwsUnsupportedError);
  });
}
