import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:app_flutter/features/profile/domain/errors/profile_failure.dart';
import 'package:app_flutter/features/profile/domain/models/profile.dart';
import 'package:app_flutter/features/profile/domain/repositories/profile_repository.dart';
import 'package:app_flutter/features/profile/domain/services/avatar_image_picker.dart';
import 'package:app_flutter/features/profile/presentation/viewmodels/profile_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/fake_avatar_services.dart';
import '../../../../helpers/fake_profile_repository.dart';

final _photoBytes = Uint8List.fromList(utf8.encode('SECRET-PHOTO-BYTES'));

Profile _profileWithAvatar() => Profile(
  id: 'user-fixture',
  name: 'Test User',
  email: 'tester@example.org',
  avatar: AvatarMetadata(
    contentType: 'image/png',
    sizeBytes: _photoBytes.length,
    width: 64,
    height: 64,
    updatedAt: DateTime.utc(2026, 12, 21),
  ),
);

void main() {
  late FakeProfileRepository repository;
  late FakeAvatarImagePicker picker;
  late FakeAvatarImageConverter converter;
  late RecordingDisplayNameSink sink;
  late ProfileViewModel viewModel;

  setUp(() {
    repository = FakeProfileRepository();
    picker = FakeAvatarImagePicker();
    converter = FakeAvatarImageConverter();
    sink = RecordingDisplayNameSink();
    viewModel = ProfileViewModel(repository, picker, converter, sink);
  });

  group('load', () {
    test('publishes the confirmed profile and announces the name', () async {
      await viewModel.load();

      expect(viewModel.profile?.name, 'Test User');
      expect(viewModel.displayName, 'Test User');
      expect(viewModel.isLoading, isFalse);
      expect(viewModel.failure, isNull);
      expect(sink.accepted, ['Test User']);
      expect(repository.fetches, 1);
    });

    test('downloads the bytes the metadata confirms', () async {
      repository.profile = _profileWithAvatar();
      repository.avatarBytes = _photoBytes;

      await viewModel.load();

      expect(viewModel.hasAvatar, isTrue);
      expect(viewModel.avatarBytes, _photoBytes);
      expect(viewModel.avatarRevision, 1);
      expect(repository.avatarDownloads, 1);
    });

    test(
      'clears shown bytes when the confirmed read carries no photo',
      () async {
        repository.profile = _profileWithAvatar();
        repository.avatarBytes = _photoBytes;
        await viewModel.load();
        expect(viewModel.avatarBytes, _photoBytes);

        repository.profile = Profile(
          id: 'user-fixture',
          name: 'Test User',
          email: 'tester@example.org',
          avatar: null,
        );
        await viewModel.load();

        expect(viewModel.avatarBytes, isNull);
        expect(viewModel.avatarRevision, 2);
        expect(viewModel.hasAvatar, isFalse);
      },
    );

    test('publishes a read failure without touching the profile', () async {
      repository.nextFailure = const StorageUnavailableFailure();

      await viewModel.load();

      expect(viewModel.failure, isA<StorageUnavailableFailure>());
      expect(viewModel.profile, isNull);
      expect(viewModel.isLoading, isFalse);
      expect(sink.accepted, isEmpty);
    });

    test('keeps the shown photo when the avatar download fails', () async {
      repository.profile = _profileWithAvatar();
      repository.avatarBytes = _photoBytes;
      await viewModel.load();

      repository.downloadFailure = const ServiceUnavailableFailure();
      await viewModel.load();

      expect(viewModel.avatarBytes, _photoBytes);
      expect(viewModel.failure, isA<ServiceUnavailableFailure>());
      expect(viewModel.avatarLoadFailed, isTrue);
    });

    test('discards a late response after dispose', () async {
      final gate = Completer<void>();
      repository.fetchGate = gate;
      final pending = viewModel.load();
      await Future<void>.delayed(Duration.zero);
      viewModel.dispose();
      gate.complete();
      await pending;

      expect(viewModel.profile, isNull);
      expect(sink.accepted, isEmpty);
    });
  });

  group('saveName', () {
    test('saves the trimmed name and announces it', () async {
      final saved = await viewModel.saveName('  New Name  ');

      expect(saved, isTrue);
      expect(repository.updatedNames, ['New Name']);
      expect(viewModel.profile?.name, 'New Name');
      expect(sink.accepted, ['New Name']);
      expect(viewModel.isSavingName, isFalse);
    });

    test('rejects a malformed name without spending a request', () async {
      expect(await viewModel.saveName('   '), isFalse);
      expect(
        await viewModel.saveName('x' * (ProfileRepository.maxNameLength + 1)),
        isFalse,
      );

      expect(repository.nameUpdates, 0);
      expect(viewModel.failure, isA<InvalidNameFailure>());
      expect(viewModel.avatarLoadFailed, isFalse);
    });

    test('clears avatarLoadFailed when rejecting an invalid name', () async {
      repository.profile = _profileWithAvatar();
      repository.downloadFailure = const ServiceUnavailableFailure();
      await viewModel.load();
      expect(viewModel.avatarLoadFailed, isTrue);

      await viewModel.saveName('   ');

      expect(viewModel.failure, isA<InvalidNameFailure>());
      expect(viewModel.avatarLoadFailed, isFalse);
    });

    test('publishes a write failure and keeps the confirmed profile', () async {
      await viewModel.load();
      repository.nextFailure = const ServiceUnavailableFailure();

      final saved = await viewModel.saveName('New Name');

      expect(saved, isFalse);
      expect(viewModel.failure, isA<ServiceUnavailableFailure>());
      expect(viewModel.profile?.name, 'Test User');
    });

    test('reloads the confirmed state on a conflict', () async {
      await viewModel.load();
      repository.nextFailure = const ConflictFailure();

      final saved = await viewModel.saveName('New Name');

      expect(saved, isFalse);
      expect(repository.fetches, 2);
      expect(viewModel.failure, isA<ConflictFailure>());
      expect(viewModel.profile?.name, 'Test User');
    });
  });

  group('changePhoto', () {
    test('is silent when the selection is cancelled', () async {
      picker.nextSelection = null;

      await viewModel.changePhoto(AvatarImageOrigin.gallery);

      expect(picker.pickedOrigins, [AvatarImageOrigin.gallery]);
      expect(repository.avatarUploads, 0);
      expect(viewModel.failure, isNull);
      expect(viewModel.isChangingPhoto, isFalse);
    });

    test('converts, uploads and shows the new photo', () async {
      picker.nextSelection = _photoBytes;

      await viewModel.changePhoto(AvatarImageOrigin.camera);

      expect(converter.converted, [_photoBytes]);
      expect(repository.uploadedAvatars, [_photoBytes]);
      expect(viewModel.avatarBytes, _photoBytes);
      expect(viewModel.avatarRevision, 1);
      expect(viewModel.hasAvatar, isTrue);
      expect(viewModel.failure, isNull);
    });

    test('keeps the previous photo on a conversion failure', () async {
      repository.profile = _profileWithAvatar();
      repository.avatarBytes = _photoBytes;
      await viewModel.load();
      converter.nextFailure = const InvalidImageFailure();
      picker.nextSelection = _photoBytes;

      await viewModel.changePhoto(AvatarImageOrigin.gallery);

      expect(viewModel.failure, isA<InvalidImageFailure>());
      expect(repository.avatarUploads, 0);
      expect(viewModel.avatarBytes, _photoBytes);
    });

    test('maps a platform picker failure', () async {
      picker.nextFailure = StateError('no gallery available');

      await viewModel.changePhoto(AvatarImageOrigin.gallery);

      expect(viewModel.failure, isA<UnexpectedResponseFailure>());
      expect(repository.avatarUploads, 0);
    });

    test('reloads the confirmed state on a conflict after upload', () async {
      await viewModel.load();
      repository.nextFailure = const ConflictFailure();
      picker.nextSelection = _photoBytes;

      await viewModel.changePhoto(AvatarImageOrigin.gallery);

      expect(viewModel.failure, isA<ConflictFailure>());
      expect(repository.fetches, 2);
      expect(viewModel.avatarBytes, isNull);
    });
  });

  group('removePhoto', () {
    test('removes the photo and clears the displayed bytes', () async {
      repository.profile = _profileWithAvatar();
      repository.avatarBytes = _photoBytes;
      await viewModel.load();

      await viewModel.removePhoto();

      expect(repository.avatarDeletions, 1);
      expect(viewModel.avatarBytes, isNull);
      expect(viewModel.hasAvatar, isFalse);
      expect(viewModel.failure, isNull);
      expect(viewModel.isRemovingPhoto, isFalse);
    });

    test('publishes a removal failure and keeps the photo', () async {
      repository.profile = _profileWithAvatar();
      repository.avatarBytes = _photoBytes;
      await viewModel.load();
      repository.nextFailure = const StorageUnavailableFailure();

      await viewModel.removePhoto();

      expect(viewModel.failure, isA<StorageUnavailableFailure>());
      expect(viewModel.avatarBytes, _photoBytes);
    });
  });

  group('lifecycle', () {
    test('never dumps the avatar bytes in the view-model dump', () async {
      picker.nextSelection = _photoBytes;
      await viewModel.changePhoto(AvatarImageOrigin.gallery);

      expect(viewModel.avatarBytes, _photoBytes);
      expect(viewModel.toString(), isNot(contains('SECRET-PHOTO-BYTES')));
    });

    test('clearFailure resets failure and avatarLoadFailed', () async {
      repository.profile = _profileWithAvatar();
      repository.downloadFailure = const ServiceUnavailableFailure();
      await viewModel.load();
      expect(viewModel.failure, isA<ServiceUnavailableFailure>());
      expect(viewModel.avatarLoadFailed, isTrue);

      viewModel.clearFailure();

      expect(viewModel.failure, isNull);
      expect(viewModel.avatarLoadFailed, isFalse);
      expect(viewModel.profile?.name, 'Test User');
    });

    test('refuses operations after dispose', () async {
      await viewModel.load();
      viewModel.dispose();

      expect(await viewModel.saveName('New Name'), isFalse);
      await viewModel.changePhoto(AvatarImageOrigin.gallery);
      await viewModel.removePhoto();
      await viewModel.load();

      expect(repository.nameUpdates, 0);
      expect(repository.avatarUploads, 0);
      expect(repository.avatarDeletions, 0);
      expect(picker.picks, 0);
    });
  });
}
