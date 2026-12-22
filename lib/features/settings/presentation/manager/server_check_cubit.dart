import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/network/api_health.dart';
import '../../../../core/utils/request_cancellation.dart';
import '../../../../core/utils/result.dart';

part 'server_check_state.dart';

class ServerCheckCubit extends Cubit<ServerCheckState> {
  ServerCheckCubit(this._check) : super(ServerCheckState.initial);

  final ResultFuture<ApiHealth> Function({RequestCancellation? cancellation})
  _check;
  RequestCancellation? _request;

  Future<void> check() async {
    if (_request != null) return;
    final token = _request = RequestCancellation();
    emit(ServerCheckState.checking);
    try {
      final result = await _check(cancellation: token);
      if (isClosed) return;
      emit(
        result.fold(
          (_) => ServerCheckState.offline,
          (health) => health.isHealthy
              ? ServerCheckState.online
              : ServerCheckState.offline,
        ),
      );
    } catch (_) {
      if (!isClosed) emit(ServerCheckState.offline);
    } finally {
      _request = null;
    }
  }

  @override
  Future<void> close() {
    _request?.cancel();
    return super.close();
  }
}
