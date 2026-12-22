import 'dart:typed_data';

import 'package:app_flutter/features/profile/profile.dart';

import 'fake_profile_repository.dart';

/// In-memory [AvatarImagePicker] for presentation tests.
class FakeAvatarImagePicker implements AvatarImagePicker {
  /// Bytes the next [pick] returns; null simulates a cancelled selection.
  Uint8List? nextSelection;

  /// Failure thrown by the next [pick]; cleared after use.
  Object? nextFailure;

  /// Number of [pick] calls.
  int picks = 0;

  /// Origins passed to [pick], in call order.
  final pickedOrigins = <AvatarImageOrigin>[];

  @override
  Future<Uint8List?> pick(AvatarImageOrigin origin) async {
    picks++;
    pickedOrigins.add(origin);
    final failure = nextFailure;
    nextFailure = null;
    if (failure != null) throw failure;
    return nextSelection;
  }
}

/// In-memory [AvatarImageConverter] for presentation tests.
class FakeAvatarImageConverter implements AvatarImageConverter {
  /// Failure thrown by the next [convert]; cleared after use.
  ProfileFailure? nextFailure;

  /// Number of [convert] calls.
  int converts = 0;

  /// Sources passed to [convert], in call order.
  final converted = <Uint8List>[];

  @override
  Future<Uint8List> convert(Uint8List source) async {
    converts++;
    converted.add(source);
    final failure = nextFailure;
    nextFailure = null;
    if (failure != null) throw failure;
    return source;
  }
}

/// [ProfileDisplayNameSink] that records the announced names.
class RecordingDisplayNameSink implements ProfileDisplayNameSink {
  /// Names announced through [accept], in call order.
  final accepted = <String>[];

  @override
  void accept(String name) => accepted.add(name);
}

/// Builds a [ProfileViewModel] wired to in-memory fakes for presentation
/// tests that only need the profile screen rendered, without transport or
/// server.
ProfileViewModel createFakeProfileViewModel() => ProfileViewModel(
  FakeProfileRepository(),
  FakeAvatarImagePicker(),
  FakeAvatarImageConverter(),
  RecordingDisplayNameSink(),
);
