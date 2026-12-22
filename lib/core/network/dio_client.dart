import 'package:dio/dio.dart';
import 'package:roeya/core/errors/exceptions.dart';
import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:injectable/injectable.dart';
import 'package:roeya/core/constants/api_constants.dart';
import 'package:roeya/core/network/api_origin_policy.dart';
import 'package:roeya/core/services/local_storage_service.dart';

/// One transport for the existing Flask API. Never logs URLs, bodies or tokens.
@lazySingleton
class DioClient {
  DioClient(this._localStorage) {
    _dio = Dio(
      BaseOptions(
        baseUrl: ApiConstants.baseUrl,
        connectTimeout: ApiConstants.connectTimeout,
        receiveTimeout: ApiConstants.receiveTimeout,
        sendTimeout: ApiConstants.sendTimeout,
        headers: const {'Accept': 'application/json'},
        // HTTP bodies, including errors, belong to the data layer.
        contentType: Headers.jsonContentType,
        followRedirects: false,
      ),
    );
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final base = Uri.tryParse(ApiConstants.baseUrl);
          final uri = options.uri;
          if (!ApiOriginPolicy.allows(
            base: base,
            request: uri,
            allowHttp: !kReleaseMode,
          )) {
            handler.reject(
              DioException(
                requestOptions: options,
                type: DioExceptionType.unknown,
                message: 'Configure a valid ROEYA_API_BASE_URL. Release requires HTTPS.',
              ),
            );
            return;
          }
          options.headers['Accept-Language'] = _localStorage.getLocaleCode();
          try {
            if (options.method == 'POST' &&
                const {
                  ApiConstants.generateDesign,
                  ApiConstants.furnitureVisualSearch,
                  '/api/classify-style',
                }.contains(uri.path) &&
                Firebase.apps.isNotEmpty) {
              final user = FirebaseAuth.instance.currentUser;
              final token = await user?.getIdToken();
              if (user?.uid != FirebaseAuth.instance.currentUser?.uid) {
                throw StateError('Account changed while authorizing request.');
              }
              if (token != null) {
                options.headers['Authorization'] = 'Bearer $token';
              }
            }
          } catch (_) {
            handler.reject(
              DioException(
                requestOptions: options,
                type: DioExceptionType.unknown,
                error: const AuthException(
                  'Session refresh failed.',
                  code: 'SESSION_REFRESH',
                ),
              ),
            );
            return;
          }
          handler.next(options);
        },
      ),
    );
  }

  final LocalStorageService _localStorage;
  late final Dio _dio;

  /// Exposed for future typed data sources and adapter-based transport tests.
  Dio get client => _dio;

  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) => _dio.get<T>(
    path,
    queryParameters: queryParameters,
    options: options,
    cancelToken: cancelToken,
  );

  Future<Response<T>> post<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) => _dio.post<T>(
    path,
    data: data,
    queryParameters: queryParameters,
    options: options,
    cancelToken: cancelToken,
  );

  @disposeMethod
  void dispose() => _dio.close(force: true);
}
