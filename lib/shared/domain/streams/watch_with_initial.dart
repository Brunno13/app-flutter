import 'dart:async';

/// Emits [readCurrent] immediately and forwards subsequent [updates] until the
/// listener cancels or [updates] closes.
Stream<T> watchWithInitial<T>(
  Stream<T> updates,
  T Function() readCurrent,
) async* {
  final forwarder = StreamController<T>();
  final subscription = updates.listen(forwarder.add, onDone: forwarder.close);
  try {
    forwarder.add(readCurrent());
    yield* forwarder.stream;
  } finally {
    await subscription.cancel();
    await forwarder.close();
  }
}
