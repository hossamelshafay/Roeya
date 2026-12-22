/// Validates configured HTTP origins without calling Uri.origin on unsafe URIs.
abstract final class ApiOriginPolicy {
  static bool allows({
    required Uri? base,
    required Uri request,
    required bool allowHttp,
  }) {
    if (base == null ||
        !_isHttpOrigin(base, allowHttp) ||
        !_isHttpOrigin(request, allowHttp) ||
        base.hasQuery ||
        base.hasFragment) {
      return false;
    }
    return base.scheme == request.scheme &&
        base.host == request.host &&
        base.port == request.port;
  }

  static bool _isHttpOrigin(Uri uri, bool allowHttp) =>
      uri.hasAuthority &&
      uri.host.isNotEmpty &&
      uri.userInfo.isEmpty &&
      (uri.scheme == 'https' || (allowHttp && uri.scheme == 'http'));
}
