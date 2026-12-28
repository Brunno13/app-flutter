import 'package:app_flutter/shared/domain/features/feature_badge.dart';
import 'package:app_flutter/shared/domain/network/iso_utc_parser.dart';
import 'package:app_flutter/shared/domain/version/app_version.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppVersion', () {
    test('parses valid MAJOR.MINOR.PATCH strings and compares accurately', () {
      final v100 = AppVersion.tryParse('1.0.0')!;
      final v110 = AppVersion.tryParse(' 1.1.0 ')!;
      final v111 = AppVersion.tryParse('1.1.1')!;
      final v200 = AppVersion.tryParse('2.0.0')!;

      expect(v100.toString(), '1.0.0');
      expect(v110, const AppVersion(1, 1, 0));
      expect(v110.hashCode, const AppVersion(1, 1, 0).hashCode);
      expect(v110.isNewerThan(v100), isTrue);
      expect(v111.isNewerThan(v110), isTrue);
      expect(v200.isNewerThan(v111), isTrue);
      expect(v100.isNewerThan(v110), isFalse);
      expect(v110.isNewerThan(v110), isFalse);
    });

    test('rejects invalid or non-strict version strings', () {
      for (final raw in <String?>[
        null,
        '',
        '   ',
        '1',
        '1.2',
        '1.2.3.4',
        'v1.2.3',
        '1.2.3-beta',
        '1.2.3+1',
        '-1.0.0',
        'a.b.c',
        '01.2.3',
        '1.02.3',
        '1.2.03',
      ]) {
        expect(AppVersion.tryParse(raw), isNull, reason: 'raw=$raw');
      }
    });
  });

  group('feature badge and UTC parser', () {
    test('parseFeatureBadgeTone accepts canonical tones only', () {
      expect(parseFeatureBadgeTone('primary'), FeatureBadgeTone.primary);
      expect(parseFeatureBadgeTone('success'), FeatureBadgeTone.success);
      expect(parseFeatureBadgeTone('neutral'), FeatureBadgeTone.neutral);
      expect(parseFeatureBadgeTone(null), isNull);
      expect(parseFeatureBadgeTone('error'), isNull);
      expect(parseFeatureBadgeTone(42), isNull);
    });

    test('parseIsoUtcInstant requires explicit UTC suffix', () {
      expect(
        parseIsoUtcInstant('2026-12-27T21:00:00Z'),
        DateTime.utc(2026, 12, 27, 21),
      );
      expect(
        parseIsoUtcInstant('2026-12-27T21:00:00.123+00:00'),
        DateTime.utc(2026, 12, 27, 21, 0, 0, 123),
      );
      expect(parseIsoUtcInstant('2026-12-27T21:00:00'), isNull);
      expect(parseIsoUtcInstant(''), isNull);
      expect(parseIsoUtcInstant(123), isNull);
    });
  });
}
