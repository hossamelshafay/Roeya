import 'package:flutter/foundation.dart';

/// API endpoint constants matching the `roeya_ai` Flask backend.
abstract final class ApiConstants {
  /// Override at build/run time via:
  /// `--dart-define=ROEYA_API_BASE_URL=https://your-host`
  /// Defaults to emulator loopback in debug; release must supply HTTPS.
  static const _configured = String.fromEnvironment('ROEYA_API_BASE_URL');
  static const _phoneHost = '192.168.1.9';
  static String _debugHost = '10.0.2.2';
  static String get baseUrl => _configured.isNotEmpty || !kDebugMode
      ? _configured
      : 'http://$_debugHost:5000';

  /// Physical development devices use the current Wi-Fi backend address.
  /// Select before constructing Dio. Never send a failed POST to another host.
  static void configureDebugDevice({required bool emulator}) {
    if (kDebugMode) _debugHost = emulator ? '10.0.2.2' : _phoneHost;
  }

  static const Duration connectTimeout = Duration(seconds: 15);
  // The backend can perform analysis, concept generation and three image
  // attempts sequentially. Do not abort at the provider's per-attempt timeout.
  static const Duration receiveTimeout = Duration(minutes: 8);
  static const Duration sendTimeout = Duration(seconds: 30);

  // Health
  static const String health = '/api/health';

  // Interior Design Generation (Gemini Vision + Concept + Cloudflare FLUX.2)
  static const String generateDesign = '/api/generate-design';

  // Furniture Estimator & Catalog (CatBoost_d8_i900 + IKEA US 2025)
  static const String furnitureCategories = '/furniture/categories';
  static const String furnitureFilters = '/furniture/filters';
  static const String furniturePredict = '/furniture/predict';
  static const String furnitureRecommend = '/furniture/recommend';
  static const String furnitureVisualSearch = '/furniture/visual-search';
  static const String furnitureImagesBase = '/furniture/images';

  static String furnitureProduct(String identifier) =>
      '/furniture/products/${Uri.encodeComponent(identifier)}';

  static String furnitureImageUrl(String relativePath) {
    var cleaned = relativePath.replaceAll('\\', '/');
    if (cleaned.startsWith('/')) cleaned = cleaned.substring(1);
    // Uri parsing normalizes dot segments, including percent-encoded dots.
    // Validate the original segments first, keeping valid URL encoding intact.
    try {
      for (final segment in cleaned.split('/')) {
        final decoded = Uri.decodeComponent(segment);
        if (decoded == '.' ||
            decoded == '..' ||
            decoded.contains('/') ||
            decoded.contains('\\')) {
          throw ArgumentError('Expected a relative furniture image path.');
        }
      }
    } on FormatException {
      throw ArgumentError('Expected a valid encoded furniture image path.');
    }
    final uri = Uri.tryParse(cleaned);
    if (uri == null ||
        uri.hasScheme ||
        uri.hasAuthority ||
        uri.hasQuery ||
        uri.hasFragment ||
        uri.pathSegments.any((part) => part == '..' || part == '.')) {
      throw ArgumentError('Expected a relative furniture image path.');
    }
    if (cleaned.startsWith('furniture/images/')) {
      cleaned = cleaned.substring('furniture/images/'.length);
    }
    if (!cleaned.startsWith('images-us/')) {
      throw ArgumentError('Expected an images-us product image.');
    }
    final root = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
    return '$root$furnitureImagesBase/$cleaned';
  }
}
