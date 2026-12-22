import 'dart:async';

import 'package:dio/dio.dart';

import '../utils/request_cancellation.dart';

extension DioCancellation on RequestCancellation {
  CancelToken toDioToken() {
    final token = CancelToken();
    if (isCancelled) {
      token.cancel();
    } else {
      unawaited(whenCancelled.then((_) => token.cancel()));
    }
    return token;
  }
}
