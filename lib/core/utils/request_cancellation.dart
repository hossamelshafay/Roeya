import 'dart:async';

/// Request lifetime shared by a ViewModel and its repository.
final class RequestCancellation {
  final _cancelled = Completer<void>.sync();

  bool get isCancelled => _cancelled.isCompleted;
  Future<void> get whenCancelled => _cancelled.future;

  void cancel() {
    if (!isCancelled) _cancelled.complete();
  }
}
