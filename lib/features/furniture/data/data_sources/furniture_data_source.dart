import 'dart:typed_data';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/network/response_fields.dart';
import '../../domain/entities/furniture_catalog.dart';
import '../../domain/entities/furniture_request.dart';
import '../models/furniture_response.dart';

@lazySingleton
class FurnitureDataSource {
  FurnitureDataSource(this._client);
  final DioClient _client;
  static Options get _requestOptions =>
      Options(receiveTimeout: const Duration(seconds: 30));
  final _images = <String, Future<Uint8List>>{};

  Future<List<FurnitureCategory>> categories(CancelToken token) async =>
      FurnitureResponse.categories(
        jsonObject(
          (await _client.get<Object>(
            ApiConstants.furnitureCategories,
            options: _requestOptions,
            cancelToken: token,
          )).data,
        ),
      );

  Future<FurnitureFilters> filters(
    String category,
    String? subcategory,
    String? type,
    CancelToken token,
  ) async => FurnitureResponse.filters(
    jsonObject(
      (await _client.get<Object>(
        ApiConstants.furnitureFilters,
        options: _requestOptions,
        cancelToken: token,
        queryParameters: {
          'category': category,
          'subcategory': ?subcategory,
          'furniture_type': ?type,
        },
      )).data,
    ),
  );

  Future<FurnitureEstimate> predict(
    FurnitureRequest request,
    CancelToken token,
  ) async => FurnitureResponse.estimate(
    jsonObject(
      (await _client.post<Object>(
        ApiConstants.furniturePredict,
        options: _requestOptions,
        data: request.toJson(),
        cancelToken: token,
      )).data,
    ),
  );

  Future<FurniturePage> recommend(
    FurnitureRequest request,
    FurnitureEstimate? estimate,
    int offset,
    FurnitureSort sort,
    CancelToken token,
  ) async => FurnitureResponse.page(
    jsonObject(
      (await _client.post<Object>(
        ApiConstants.furnitureRecommend,
        options: _requestOptions,
        cancelToken: token,
        data: {
          ...request.toJson(),
          if (estimate case final value?) 'predicted_price_egp': value.price,
          'limit': 6,
          'offset': offset,
          'sort_by': sort.id,
        },
      )).data,
    ),
    offset,
  );

  Future<Uint8List> image(String relative) async {
    final url = ApiConstants.furnitureImageUrl(relative);
    final existing = _images.remove(url);
    final future = existing ?? _loadImage(url);
    _images[url] = future;
    if (_images.length > 32) _images.remove(_images.keys.first);
    try {
      return await future;
    } catch (_) {
      if (identical(_images[url], future)) _images.remove(url);
      rethrow;
    }
  }

  Future<Map<String, dynamic>> visualSearch(
    Uint8List bytes,
    String mime,
    CancelToken token, {
    int offset = 0,
    String? selectedClass,
  }) async {
    final response = await _client.post<Object>(
      ApiConstants.furnitureVisualSearch,
      options: _requestOptions,
      cancelToken: token,
      data: {
        'image_data_uri': 'data:$mime;base64,${base64Encode(bytes)}',
        'limit': 6,
        'offset': offset,
        'selected_class': ?selectedClass,
      },
    );
    return jsonObject(response.data);
  }

  Future<Map<String, dynamic>> product(
    String identifier,
    CancelToken token,
  ) async {
    final response = await _client.get<Object>(
      ApiConstants.furnitureProduct(identifier),
      options: _requestOptions,
      cancelToken: token,
    );
    return jsonObject(response.data);
  }

  Future<Uint8List> _loadImage(String url) async {
    final response = await _client.get<List<int>>(
      url,
      options: Options(
        receiveTimeout: const Duration(seconds: 30),
        responseType: ResponseType.bytes,
        headers: {'Accept': 'image/jpeg, image/png, image/webp'},
      ),
    );
    final bytes = response.data;
    if (bytes == null ||
        bytes.isEmpty ||
        bytes.length > 3 * 1024 * 1024 ||
        !(response.headers.value('content-type') ?? '').startsWith('image/')) {
      throw const FormatException('Invalid product image.');
    }
    return bytes is Uint8List ? bytes : Uint8List.fromList(bytes);
  }
}
