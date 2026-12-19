import 'package:app_flutter/shared/data/network/retry_after.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses plain seconds within the supported range', () {
    expect(parseRetryAfter(['30']), const Duration(seconds: 30));
    expect(parseRetryAfter(['0']), Duration.zero);
    expect(parseRetryAfter(['3600']), const Duration(seconds: 3600));
    expect(parseRetryAfter([' 45 ']), const Duration(seconds: 45));
  });

  test('reports absent and empty values as unknown', () {
    expect(parseRetryAfter(null), isNull);
    expect(parseRetryAfter([]), isNull);
    expect(parseRetryAfter(['']), isNull);
    expect(parseRetryAfter(['   ']), isNull);
  });

  test('reports duplicated values as unknown', () {
    expect(parseRetryAfter(['30', '60']), isNull);
  });

  test('reports invalid formats as unknown', () {
    for (final invalid in ['+30', '0x3c', '-0']) {
      expect(parseRetryAfter([invalid]), isNull);
    }
    expect(parseRetryAfter(['abc']), isNull);
    expect(parseRetryAfter(['1.5']), isNull);
    expect(parseRetryAfter(['-5']), isNull);
    expect(parseRetryAfter(['Wed, 21 Oct 2026 07:28:00 GMT']), isNull);
    expect(parseRetryAfter(['99999999999999999999']), isNull);
  });

  test('reports values above the supported range as unknown', () {
    expect(parseRetryAfter(['3601']), isNull);
    expect(parseRetryAfter(['30'], maxSeconds: 10), isNull);
    expect(
      parseRetryAfter(['10'], maxSeconds: 10),
      const Duration(seconds: 10),
    );
  });
}
