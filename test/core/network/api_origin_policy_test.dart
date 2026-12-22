import 'package:flutter_test/flutter_test.dart';
import 'package:roeya/core/network/api_origin_policy.dart';

void main() {
  bool allows(String base, String request, {bool allowHttp = false}) =>
      ApiOriginPolicy.allows(
        base: Uri.tryParse(base),
        request: Uri.parse(request),
        allowHttp: allowHttp,
      );

  test('accepts HTTPS paths, queries and the equivalent default port', () {
    expect(allows('https://api.example', 'https://api.example/health'), isTrue);
    expect(
      allows('https://api.example', 'https://api.example:443/items?n=2'),
      isTrue,
    );
  });

  test('HTTP is allowed only when explicitly enabled', () {
    expect(
      allows('http://10.0.2.2:5000', 'http://10.0.2.2:5000/api/health'),
      isFalse,
    );
    expect(
      allows(
        'http://10.0.2.2:5000',
        'http://10.0.2.2:5000/api/health',
        allowHttp: true,
      ),
      isTrue,
    );
  });

  test('rejects unsafe URIs without throwing during origin validation', () {
    for (final request in [
      'file:///private',
      'data:text/plain,private',
      'mailto:test@example.com',
      '/relative',
      'https://other.example/health',
      'https://api.example:444/health',
      'http://api.example/health',
      'https://user:password@api.example/health',
    ]) {
      expect(
        allows('https://api.example', request),
        isFalse,
        reason: 'Unsafe request must be rejected',
      );
    }
  });

  test('rejects missing or decorated base origins', () {
    for (final base in [
      '',
      '/relative',
      'file:///private',
      'https://api.example?key=value',
      'https://api.example#fragment',
      'https://user:password@api.example',
    ]) {
      expect(allows(base, 'https://api.example/health'), isFalse);
    }
    expect(
      ApiOriginPolicy.allows(
        base: null,
        request: Uri.parse('https://api.example'),
        allowHttp: false,
      ),
      isFalse,
    );
  });
}
