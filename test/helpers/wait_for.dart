/// Waits until [condition] holds, polling briefly, or fails after [timeout].
///
/// Storage watch events arrive asynchronously from native callbacks, so
/// tests wait for observable state instead of sleeping for a fixed time.
Future<void> waitFor(
  bool Function() condition, {
  String? reason,
  Duration timeout = const Duration(seconds: 5),
}) async {
  final deadline = DateTime.now().add(timeout);
  while (!condition()) {
    if (DateTime.now().isAfter(deadline)) {
      throw StateError(
        'Timed out after ${timeout.inMilliseconds}ms waiting for '
        '${reason ?? 'condition'}',
      );
    }
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
}
