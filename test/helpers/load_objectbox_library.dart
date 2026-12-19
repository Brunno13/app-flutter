import 'dart:ffi';
import 'dart:io';

/// Loads the ObjectBox native library into the host test process.
///
/// `flutter test` runs on the host and cannot use the Flutter plugin that
/// loads the library for app builds, so the library is downloaded per
/// platform into `.objectbox-bin/` at the project root (gitignored; see
/// `scripts/fetch_objectbox_library.sh`, which CI also runs with SHA-256
/// verification). The objectbox package then picks the library up from the
/// process on first use. Set `OBJECTBOX_LIBRARY_PATH` to load the library
/// from a custom location.
void loadObjectBoxLibraryForTests() {
  final overridePath = Platform.environment['OBJECTBOX_LIBRARY_PATH'];
  if (overridePath != null && overridePath.isNotEmpty) {
    DynamicLibrary.open(overridePath);
    return;
  }

  final String fileName;
  if (Platform.isMacOS) {
    fileName = 'libobjectbox.dylib';
  } else if (Platform.isLinux) {
    fileName = 'libobjectbox.so';
  } else if (Platform.isWindows) {
    fileName = 'objectbox.dll';
  } else {
    throw StateError(
      'Unsupported platform for ObjectBox host tests: '
      '${Platform.operatingSystem}',
    );
  }

  final path = '${Directory.current.path}/.objectbox-bin/$fileName';
  if (!File(path).existsSync()) {
    throw StateError(
      'ObjectBox native library not found at $path. Run '
      'bash scripts/fetch_objectbox_library.sh or set OBJECTBOX_LIBRARY_PATH.',
    );
  }
  DynamicLibrary.open(path);
}
