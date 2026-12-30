import 'package:app_flutter/shared/data/network/protected_request.dart';
import 'package:app_flutter/shared/domain/network/http_request.dart';
import 'package:app_flutter/shared/domain/network/network_failure.dart';
import 'package:app_flutter/shared/domain/network/renewal_outcome.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final method in HttpMethod.values.where(
    (method) => method != HttpMethod.get,
  )) {
    test(
      'a delayed 401 cannot replay ${method.name} or rotate twice',
      () async {
        var token = 'first';
        var attempts = 0;
        await expectLater(
          sendProtected(
            method: method,
            checkCurrent: () {},
            accessToken: () => token,
            renew: () async => fail('the access has already rotated'),
            send: (_) async {
              attempts++;
              token = 'second';
              throw const HttpFailure(401);
            },
          ),
          throwsA(isA<ManualRetryRequired>()),
        );
        expect(attempts, 1);
      },
    );
  }

  test(
    'a revoked response to the retry cannot terminate a newer session',
    () async {
      var token = 'first';
      final attempts = <String>[];
      await expectLater(
        sendProtected(
          method: HttpMethod.get,
          checkCurrent: () {},
          accessToken: () => token,
          renew: () async {
            token = 'second';
            return RenewalOutcome.renewed;
          },
          send: (sent) async {
            attempts.add(sent);
            if (attempts.length == 1) throw const HttpFailure(401);
            token = 'third';
            throw const HttpFailure(
              401,
              errorCode: HttpFailure.sessionRevokedCode,
            );
          },
        ),
        throwsA(isA<CancelledFailure>()),
      );
      expect(attempts, ['first', 'second']);
    },
  );
}
