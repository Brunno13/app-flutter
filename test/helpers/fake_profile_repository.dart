import 'dart:async';
import 'dart:typed_data';

import 'package:app_flutter/features/profile/profile.dart';

/// In-memory [ProfileRepository] that drives presentation tests
/// deterministically, without transport or server.
///
/// The default profile mirrors the [FakeAuthRepository] session user, so
/// the holder-identifier check of the real adapter stays satisfied.
class FakeProfileRepository implements ProfileRepository {
  /// Profile served by reads and writes; null simulates a missing account.
  Profile? profile = Profile(
    id: 'user-fixture',
    name: 'Test User',
    email: 'tester@example.org',
    avatar: null,
  );

  /// Avatar bytes served by [downloadAvatar]; null simulates absence.
  Uint8List? avatarBytes;

  /// Failure thrown by the next operation; cleared after use.
  ProfileFailure? nextFailure;

  /// Failure thrown only by [downloadAvatar]; cleared after use.
  ProfileFailure? downloadFailure;

  /// While non-null, [fetchProfile] stays in flight until completed.
  Completer<void>? fetchGate;

  /// Number of [fetchProfile] calls.
  int fetches = 0;

  /// Number of [updateName] calls.
  int nameUpdates = 0;

  /// Names passed to [updateName], in call order.
  final updatedNames = <String>[];

  /// Number of [uploadAvatar] calls.
  int avatarUploads = 0;

  /// Bytes passed to [uploadAvatar], in call order.
  final uploadedAvatars = <Uint8List>[];

  /// Number of [downloadAvatar] calls.
  int avatarDownloads = 0;

  /// Number of [deleteAvatar] calls.
  int avatarDeletions = 0;

  ProfileFailure? _takeFailure() {
    final failure = nextFailure;
    nextFailure = null;
    return failure;
  }

  /// Cached snapshot returned by [readCachedProfile] and [watchProfile].
  ProfileSnapshot? cachedSnapshot;

  @override
  ProfileSnapshot? readCachedProfile() => cachedSnapshot;

  @override
  Stream<ProfileSnapshot?> watchProfile() => const Stream.empty();

  Profile _requireProfile() {
    final current = profile;
    if (current == null) throw const AccountMissingFailure();
    return current;
  }

  @override
  Future<Profile> fetchProfile() async {
    fetches++;
    final gate = fetchGate;
    if (gate != null) await gate.future;
    final failure = _takeFailure();
    if (failure != null) throw failure;
    final result = _requireProfile();
    cachedSnapshot = ProfileSnapshot(
      profile: result,
      avatarBytes:
          result.avatar != null &&
              cachedSnapshot?.profile.avatar == result.avatar
          ? cachedSnapshot?.avatarBytes
          : null,
    );
    return result;
  }

  @override
  Future<Profile> updateName(String name) async {
    nameUpdates++;
    updatedNames.add(name);
    final failure = _takeFailure();
    if (failure != null) throw failure;
    final current = _requireProfile();
    final updated = Profile(
      id: current.id,
      name: name,
      email: current.email,
      avatar: current.avatar,
    );
    profile = updated;
    cachedSnapshot = ProfileSnapshot(
      profile: updated,
      avatarBytes: cachedSnapshot?.avatarBytes,
    );
    return updated;
  }

  @override
  Future<Profile> uploadAvatar(Uint8List pngBytes) async {
    avatarUploads++;
    uploadedAvatars.add(pngBytes);
    final failure = _takeFailure();
    if (failure != null) throw failure;
    final current = _requireProfile();
    final updated = Profile(
      id: current.id,
      name: current.name,
      email: current.email,
      avatar: AvatarMetadata(
        contentType: 'image/png',
        sizeBytes: pngBytes.length,
        width: 64,
        height: 64,
        updatedAt: DateTime.now().toUtc(),
      ),
    );
    profile = updated;
    avatarBytes = pngBytes;
    cachedSnapshot = ProfileSnapshot(profile: updated, avatarBytes: pngBytes);
    return updated;
  }

  @override
  Future<Uint8List?> downloadAvatar() async {
    avatarDownloads++;
    final failure = downloadFailure;
    downloadFailure = null;
    if (failure != null) throw failure;
    final generic = _takeFailure();
    if (generic != null) throw generic;
    if (avatarBytes == null) {
      _removeAvatar();
    } else {
      cachedSnapshot = ProfileSnapshot(
        profile: _requireProfile(),
        avatarBytes: avatarBytes,
      );
    }
    return avatarBytes;
  }

  @override
  Future<void> deleteAvatar() async {
    avatarDeletions++;
    final failure = _takeFailure();
    if (failure != null) throw failure;
    _removeAvatar();
  }

  void _removeAvatar() {
    avatarBytes = null;
    final current = _requireProfile();
    profile = Profile(
      id: current.id,
      name: current.name,
      email: current.email,
      avatar: null,
    );
    cachedSnapshot = ProfileSnapshot(profile: profile!, avatarBytes: null);
  }
}
