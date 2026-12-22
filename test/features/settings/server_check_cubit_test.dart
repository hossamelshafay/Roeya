import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roeya/core/errors/failures.dart';
import 'package:roeya/core/network/api_health.dart';
import 'package:roeya/core/utils/request_cancellation.dart';
import 'package:roeya/features/settings/presentation/manager/server_check_cubit.dart';

void main() {
  test('closing the server check cancels its active request', () async {
    final pending = Completer<Either<Failure, ApiHealth>>();
    RequestCancellation? requestCancellation;
    final cubit = ServerCheckCubit(({cancellation}) {
      requestCancellation = cancellation;
      return pending.future;
    });

    final request = cubit.check();
    expect(requestCancellation, isNotNull);
    await cubit.close();
    expect(requestCancellation!.isCancelled, isTrue);

    pending.complete(const Left(Failure.network(message: 'offline')));
    await request;
  });
}
