import 'package:app_flutter/features/profile/profile.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final updatedAt = DateTime.utc(2026, 12, 21, 22, 0, 0, 123);

  group('AvatarMetadata', () {
    test('compares by value and hashes consistently', () {
      final first = AvatarMetadata(
        contentType: 'image/png',
        sizeBytes: 48120,
        width: 512,
        height: 512,
        updatedAt: updatedAt,
      );
      final second = AvatarMetadata(
        contentType: 'image/png',
        sizeBytes: 48120,
        width: 512,
        height: 512,
        updatedAt: updatedAt,
      );
      final third = AvatarMetadata(
        contentType: 'image/png',
        sizeBytes: 48121,
        width: 512,
        height: 512,
        updatedAt: updatedAt,
      );

      expect(first, second);
      expect(first.hashCode, second.hashCode);
      expect(first, isNot(third));
    });

    test('the dump carries the invalidation key, never photo data', () {
      final metadata = AvatarMetadata(
        contentType: 'image/png',
        sizeBytes: 48120,
        width: 512,
        height: 512,
        updatedAt: updatedAt,
      );

      // The dump is a compact metadata summary: dimensions, size and the
      // updatedAt invalidation key. AvatarMetadata holds no photo payload,
      // so the dump can never carry image bytes.
      final dump = metadata.toString();
      expect(dump, contains('512x512'));
      expect(dump, contains('48120'));
      expect(dump, contains('2026-12-21'));
    });
  });

  group('Profile', () {
    test('compares by value and hashes consistently', () {
      final first = Profile(
        id: 'user-1',
        name: 'Test User',
        email: 'tester@example.org',
        avatar: null,
      );
      final second = Profile(
        id: 'user-1',
        name: 'Test User',
        email: 'tester@example.org',
        avatar: null,
      );
      final third = Profile(
        id: 'user-1',
        name: 'Other Name',
        email: 'tester@example.org',
        avatar: null,
      );

      expect(first, second);
      expect(first.hashCode, second.hashCode);
      expect(first, isNot(third));
    });

    test('the dump never carries display data', () {
      final profile = Profile(
        id: 'user-1',
        name: 'Test User',
        email: 'tester@example.org',
        avatar: null,
      );

      final dump = profile.toString();
      expect(dump, isNot(contains('Test User')));
      expect(dump, isNot(contains('tester@example.org')));
      expect(dump, isNot(contains('user-1')));
    });
  });

  group('ProfileFailure', () {
    test('every variant is a distinct const type', () {
      final failures = <ProfileFailure>[
        const InvalidNameFailure(),
        const InvalidImageFailure(),
        const ImageTooLargeFailure(),
        const ConflictFailure(),
        const UnauthorizedFailure(),
        const SessionRenewedRetryFailure(),
        const AccountMissingFailure(),
        const StorageUnavailableFailure(),
        const ServiceUnavailableFailure(),
        const ConnectionFailedFailure(),
        const TimedOutFailure(),
        const CancelledFailure(),
        const UnexpectedResponseFailure(),
      ];

      for (final failure in failures) {
        expect(failure, isA<ProfileFailure>());
        expect(failure.toString(), isNotEmpty);
      }
      // The variants stay distinguishable by type.
      expect(
        failures.map((f) => f.runtimeType).toSet(),
        hasLength(failures.length),
      );
    });
  });
}
