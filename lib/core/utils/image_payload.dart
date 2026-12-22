import 'dart:convert';
import 'dart:typed_data';

enum ImageKind {
  jpeg('image/jpeg', 'jpg'),
  png('image/png', 'png'),
  webp('image/webp', 'webp'),
  gif('image/gif', 'gif');

  const ImageKind(this.mime, this.extension);
  final String mime, extension;

  static ImageKind detect(Uint8List bytes) {
    bool starts(List<int> signature, [int offset = 0]) {
      if (bytes.length < signature.length + offset) return false;
      for (var i = 0; i < signature.length; i++) {
        if (bytes[offset + i] != signature[i]) return false;
      }
      return true;
    }

    if (starts(const [255, 216, 255])) return jpeg;
    if (starts(const [137, 80, 78, 71, 13, 10, 26, 10])) return png;
    if (starts(const [82, 73, 70, 70]) && starts(const [87, 69, 66, 80], 8)) {
      return webp;
    }
    if (starts(const [71, 73, 70, 56, 55, 97]) ||
        starts(const [71, 73, 70, 56, 57, 97])) {
      return gif;
    }
    throw const FormatException('Unsupported image.');
  }
}

class ImagePayload {
  ImagePayload(Uint8List bytes, {int maxBytes = maxUploadBytes})
    : bytes = _bounded(bytes, maxBytes),
      kind = ImageKind.detect(bytes);

  static const maxUploadBytes = 10 * 1024 * 1024;
  static const maxResultBytes = 16 * 1024 * 1024;
  final Uint8List bytes;
  final ImageKind kind;

  static Uint8List _bounded(Uint8List input, int maxBytes) {
    if (input.isEmpty || input.length > maxBytes) {
      throw const FormatException('Invalid image size.');
    }
    return input.asUnmodifiableView();
  }

  String toDataUri() => 'data:${kind.mime};base64,${base64Encode(bytes)}';

  static ImagePayload fromServer(String value, String? declaredMime) {
    var encoded = value;
    if (value.startsWith('data:')) {
      final match = RegExp(r'^data:(image/[a-z]+);base64,').firstMatch(value);
      if (match == null ||
          (declaredMime != null && match.group(1) != declaredMime)) {
        throw const FormatException('Invalid image MIME.');
      }
      declaredMime = match.group(1);
      encoded = value.substring(match.end);
    }
    if (encoded.length > ((maxResultBytes + 2) ~/ 3) * 4) {
      throw const FormatException('Image response is too large.');
    }
    final image = ImagePayload(base64Decode(encoded), maxBytes: maxResultBytes);
    if (declaredMime != null && declaredMime != image.kind.mime) {
      throw const FormatException('Image MIME mismatch.');
    }
    return image;
  }
}
