import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

/// A framed multipart body together with the content type that describes
/// it, including the boundary.
typedef AvatarMultipartBody = ({List<int> bytes, String contentType});

/// Frames [png] as the single `file` part of a multipart form request.
///
/// Pure Data helper: the published contract requires the multipart field
/// `file` and ignores the file name and the part MIME type, but the
/// framing itself must be exact. The boundary is random per call and
/// carries only characters the RFC 2046 grammar allows.
AvatarMultipartBody buildAvatarMultipart(Uint8List png) {
  final boundary = '----FlutterAvatar${_randomHex(16)}';
  final prefix = utf8.encode(
    '--$boundary\r\n'
    'Content-Disposition: form-data; name="file"; filename="avatar.png"\r\n'
    'Content-Type: image/png\r\n'
    '\r\n',
  );
  // RFC 2046 §5.1.1: the closing delimiter must be preceded by CRLF.
  final suffix = utf8.encode('\r\n--$boundary--\r\n');
  final builder = BytesBuilder(copy: false)
    ..add(prefix)
    ..add(png)
    ..add(suffix);
  return (
    bytes: builder.takeBytes(),
    contentType: 'multipart/form-data; boundary=$boundary',
  );
}

final Random _random = Random.secure();

String _randomHex(int length) {
  const digits = '0123456789abcdef';
  return List.generate(
    length,
    (_) => digits[_random.nextInt(digits.length)],
  ).join();
}
