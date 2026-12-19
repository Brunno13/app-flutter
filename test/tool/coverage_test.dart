import 'package:flutter_test/flutter_test.dart';

import '../../tool/check_coverage.dart' as coverage;

void main() {
  const sample =
      'SF:C:\\app\\lib\\example.dart\r\nDA:1,2\r\nDA:3,0\r\nLF:2\r\nLH:1\r\nend_of_record\r\n';
  test('normalizes Windows paths and counts lines, not executions', () {
    expect(coverage.readLcov(sample, 'C:/app'), {
      'lib/example.dart': (hit: 1, found: 2),
    });
  });

  test('accepts relative and checkout-local paths across platforms', () {
    const file = 'lib/example.dart';
    expect(coverage.sourcePath('./$file', '/work'), file);
    expect(coverage.sourcePath('/work/$file', '/work'), file);
    expect(coverage.sourcePath('/Users/dev/app/$file', '/Users/dev/app'), file);
    expect(coverage.sourcePath(r'lib\example.dart', r'C:\app'), file);
    expect(coverage.sourcePath('c:/app/$file', r'C:\App'), file);
    expect(coverage.sourcePath('/work2/$file', '/work'), isNot(file));
  });

  test('only accepts one optional decimal percentage from 0 to 100', () {
    expect(coverage.parseMinimum([]), isNull);
    expect(coverage.parseMinimum(['0']), 0);
    expect(coverage.parseMinimum(['100']), 100);
    for (final value in ['', '-1', '101', '90.5', '0x50', 'abc']) {
      expect(() => coverage.parseMinimum([value]), throwsFormatException);
    }
    expect(() => coverage.parseMinimum(['1', '2']), throwsFormatException);
  });

  test('rejects truncated, inconsistent or duplicate records and lines', () {
    for (final data in [
      '',
      '   ',
      sample.replaceFirst('LF:2', 'LF:1'),
      sample.replaceFirst('DA:1,2', 'DA:1,-1'),
      sample.replaceFirst('end_of_record', ''),
      sample.replaceFirst('LH:1', 'LH:2'),
      sample + sample,
      sample.replaceFirst('DA:3', 'DA:1'),
    ]) {
      expect(() => coverage.readLcov(data, 'C:/app'), throwsFormatException);
    }
  });

  test('excludes generated suffixes without hiding authored files', () {
    expect(
      ['a.g.dart', 'b.config.dart', 'c.freezed.dart'].every(coverage.generated),
      isTrue,
    );
    expect(coverage.generated('a.g.dart.backup.dart'), isFalse);
  });

  test('missing and unexecuted behavior fail even without a threshold', () {
    expect(() => coverage.checkBehavior({}, null), throwsFormatException);
    final data = {
      for (final file in coverage.behavior) file: (hit: 1, found: 1),
    };
    for (final file in coverage.behavior) {
      final partial = {...data}..remove(file);
      expect(
        () => coverage.checkBehavior(partial, null),
        throwsFormatException,
      );
      partial[file] = (hit: 0, found: 1);
      expect(() => coverage.checkBehavior(partial, 0), throwsFormatException);
    }
  });

  test('uses weighted totals and includes the exact threshold', () {
    final data = {
      for (final file in coverage.behavior) file: (hit: 1, found: 1),
    };
    data[coverage.behavior.first] = (hit: 2, found: 3);
    // Weighted totals are (n + 1) hits over (n + 2) lines for any set size.
    final files = coverage.behavior.length;
    final passing = ((files + 1) * 100 / (files + 2)).floor();
    coverage.checkBehavior(data, passing);
    expect(
      () => coverage.checkBehavior(data, passing + 1),
      throwsFormatException,
    );
    coverage.checkBehavior(data, passing);
  });
}
