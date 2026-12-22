import 'package:flutter_test/flutter_test.dart';
import 'package:roeya/core/network/dio_cancellation.dart';
import 'package:roeya/core/utils/request_cancellation.dart';

void main() {
  test('propagates cancellation to all attached transport requests', () async {
    final request = RequestCancellation();
    final first = request.toDioToken();
    final second = request.toDioToken();

    request.cancel();
    request.cancel();

    await request.whenCancelled;
    expect(first.isCancelled, isTrue);
    expect(second.isCancelled, isTrue);
    expect(request.toDioToken().isCancelled, isTrue);
  });
}
