import 'package:flutter/services.dart';
import 'package:injectable/injectable.dart';

@lazySingleton
class AndroidMediaService {
  const AndroidMediaService();
  static const _channel = MethodChannel('roeya/media');

  Future<Uint8List?> pickImage() =>
      _channel.invokeMethod<Uint8List>('pickImage');

  Future<bool> save(
    Uint8List bytes,
    String mime,
    String extension, {
    bool pdf = false,
  }) async =>
      await _channel.invokeMethod<bool>('save', {
        'bytes': bytes,
        'mime': mime,
        'name': 'ROEYA-design.$extension',
        'pdf': pdf,
      }) ??
      false;

  Future<void> share(Uint8List bytes, String mime, String extension) =>
      _channel.invokeMethod<void>('share', {
        'bytes': bytes,
        'mime': mime,
        'name': 'ROEYA-design.$extension',
      });
}
