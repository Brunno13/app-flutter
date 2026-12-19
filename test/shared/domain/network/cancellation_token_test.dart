import 'package:app_flutter/shared/domain/network/cancellation_token.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('starts uncancelled and reports cancellation once', () async {
    final token = CancellationToken();
    expect(token.isCancelled, isFalse);

    final pending = token.whenCancelled;
    token.cancel();
    token.cancel(); // idempotent

    expect(token.isCancelled, isTrue);
    await expectLater(pending, completes);
  });

  test('whenCancelled completes immediately after cancellation', () async {
    final token = CancellationToken()..cancel();

    var completed = false;
    token.whenCancelled.then((_) => completed = true);
    await Future<void>.delayed(Duration.zero);

    expect(completed, isTrue);
  });

  test('whenCancelled stays pending until cancelled', () async {
    final token = CancellationToken();

    var completed = false;
    token.whenCancelled.then((_) => completed = true);
    await Future<void>.delayed(Duration.zero);
    expect(completed, isFalse);

    token.cancel();
    await Future<void>.delayed(Duration.zero);
    expect(completed, isTrue);
  });
}
