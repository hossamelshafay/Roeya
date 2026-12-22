import 'package:equatable/equatable.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:roeya/core/errors/failures.dart';
import 'package:roeya/features/settings/data/repos/settings_repo.dart';

part 'app_settings_state.dart';

@lazySingleton
class AppSettingsCubit extends Cubit<AppSettingsState> {
  AppSettingsCubit(this._repository)
    : super(
        AppSettingsState(
          themeMode: ThemeMode.values.byName(_repository.themeMode.name),
          locale: Locale(_repository.localeCode),
        ),
      );

  final SettingsRepository _repository;
  // Serialize changes so rapid selections persist and emit in the same order.
  Future<void> _pending = Future.value();

  Future<void> setThemeMode(ThemeMode mode) => _enqueue(() async {
    final result = await _repository.saveThemeMode(
      ThemePreference.values.byName(mode.name),
    );
    if (isClosed) return;
    result.fold(
      (failure) => emit(state.copyWith(failure: failure)),
      (_) => emit(state.copyWith(themeMode: mode)),
    );
  });

  Future<void> setLocale(Locale locale) => _enqueue(() async {
    final result = await _repository.saveLocale(locale.languageCode);
    if (isClosed) return;
    result.fold(
      (failure) => emit(state.copyWith(failure: failure)),
      (_) => emit(state.copyWith(locale: Locale(locale.languageCode))),
    );
  });

  Future<void> _enqueue(Future<void> Function() change) {
    if (isClosed) return Future.value();
    _pending = _pending.then((_) => isClosed ? null : change());
    return _pending;
  }

  @override
  @disposeMethod
  Future<void> close() async {
    await _pending;
    await super.close();
  }
}
