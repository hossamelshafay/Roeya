import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import 'package:roeya/core/utils/image_payload.dart';

/// Authenticated Firebase Storage REST adapter. Never creates public download URLs.
class PrivateProjectMedia {
  PrivateProjectMedia(this._auth, {Dio? transport})
    : _dio =
          transport ??
          Dio(
            BaseOptions(
              connectTimeout: const Duration(seconds: 15),
              receiveTimeout: const Duration(seconds: 45),
              sendTimeout: const Duration(seconds: 45),
              followRedirects: false,
            ),
          );
  final FirebaseAuth _auth;
  final Dio _dio;

  String _object(String uid, String id, String extension, String name) {
    if (_auth.currentUser?.uid != uid ||
        !RegExp(r'^[a-zA-Z0-9_-]+$').hasMatch(id) ||
        !['jpg', 'png', 'webp', 'gif'].contains(extension) ||
        !['render', 'space', 'reference', 'logo'].contains(name)) {
      throw StateError('Invalid project owner or media path.');
    }
    return 'users/$uid/projects/$id/$name.$extension';
  }

  String get _bucket {
    final bucket = Firebase.app().options.storageBucket;
    if (bucket == null || bucket.isEmpty) {
      throw StateError('Storage is not configured.');
    }
    return 'https://firebasestorage.googleapis.com/v0/b/${Uri.encodeComponent(bucket)}/o';
  }

  Future<Options> _options(
    String uid, {
    String? mime,
    ResponseType? responseType,
  }) async {
    final user = _auth.currentUser;
    if (user == null || user.uid != uid) throw StateError('Session changed.');
    final token = await user.getIdToken();
    if (_auth.currentUser?.uid != uid || token == null) {
      throw StateError('Session changed.');
    }
    return Options(
      headers: {'Authorization': 'Firebase $token'},
      contentType: mime,
      responseType: responseType,
    );
  }

  Future<void> upload(
    String uid,
    String id,
    ImagePayload image, {
    String name = 'render',
  }) async {
    final object = _object(uid, id, image.kind.extension, name);
    await _dio.post<Object>(
      _bucket,
      queryParameters: {'uploadType': 'media', 'name': object},
      data: Stream.value(image.bytes),
      options: (await _options(uid, mime: image.kind.mime))
        ..headers?['Content-Length'] = image.bytes.length,
    );
  }

  Future<ImagePayload> read(
    String uid,
    String id,
    String extension, {
    String name = 'render',
  }) async {
    final object = _object(uid, id, extension, name);
    final response = await _dio.get<ResponseBody>(
      '$_bucket/${Uri.encodeComponent(object)}',
      queryParameters: {'alt': 'media'},
      options: await _options(uid, responseType: ResponseType.stream),
    );
    final builder = BytesBuilder(copy: false);
    await for (final chunk in response.data!.stream) {
      if (builder.length + chunk.length > ImagePayload.maxResultBytes) {
        throw const FormatException('Saved image is too large.');
      }
      builder.add(chunk);
    }
    if (_auth.currentUser?.uid != uid) throw StateError('Session changed.');
    return ImagePayload(
      builder.takeBytes(),
      maxBytes: ImagePayload.maxResultBytes,
    );
  }

  Future<void> delete(
    String uid,
    String id,
    String extension, {
    String name = 'render',
  }) async {
    final object = _object(uid, id, extension, name);
    try {
      await _dio.delete<Object>(
        '$_bucket/${Uri.encodeComponent(object)}',
        options: await _options(uid),
      );
    } on DioException catch (error) {
      if (error.response?.statusCode != 404) rethrow;
    }
  }
}
