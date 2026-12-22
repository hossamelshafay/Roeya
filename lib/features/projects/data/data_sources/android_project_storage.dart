import 'package:flutter/services.dart';

class AndroidProjectStorage {
  const AndroidProjectStorage();

  static const _channel = MethodChannel('roeya/projects');

  Future<T?> invoke<T>(
    String method,
    String owner, {
    String? id,
    String? part,
    Uint8List? bytes,
  }) => _channel.invokeMethod<T>(method, {
    'owner': owner,
    'id': ?id,
    'part': ?part,
    'bytes': ?bytes,
  });
}
