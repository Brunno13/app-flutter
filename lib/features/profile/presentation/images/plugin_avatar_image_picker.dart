import 'dart:typed_data';

import 'package:app_flutter/features/profile/domain/services/avatar_image_picker.dart';
import 'package:image_picker/image_picker.dart';

/// [AvatarImagePicker] backed by the image_picker plugin.
///
/// The platform picker returns the selected file and the bytes are
/// forwarded unmodified to the converter, which owns the contract shape.
/// The gallery source uses the system photo picker on recent platforms,
/// which requires no runtime permission; the camera source requires the
/// camera usage description declared in the iOS Info.plist. A selection
/// cancelled by the user resolves to null.
class PluginAvatarImagePicker implements AvatarImagePicker {
  PluginAvatarImagePicker({ImagePicker? picker})
    : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  @override
  Future<Uint8List?> pick(AvatarImageOrigin origin) async {
    const sources = {
      AvatarImageOrigin.camera: ImageSource.camera,
      AvatarImageOrigin.gallery: ImageSource.gallery,
    };
    final selected = await _picker.pickImage(
      source: sources[origin]!,
      requestFullMetadata: false,
    );
    if (selected == null) return null;
    return selected.readAsBytes();
  }
}
