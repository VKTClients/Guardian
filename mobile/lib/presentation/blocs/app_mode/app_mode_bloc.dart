import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';

import '../../../data/datasources/local/settings_local_datasource.dart';

part 'app_mode_event.dart';
part 'app_mode_state.dart';

enum AppMode {
  normal,
  driving,
  commuting,
}

class AppModeBloc extends Bloc<AppModeEvent, AppModeState> {
  final SettingsLocalDataSource settingsLocalDataSource;

  AppModeBloc({required this.settingsLocalDataSource})
      : super(const AppModeState(mode: AppMode.normal)) {
    on<AppModeChanged>(_onModeChanged);
    on<AppModeLoaded>(_onModeLoaded);
  }

  Future<void> _onModeChanged(
    AppModeChanged event,
    Emitter<AppModeState> emit,
  ) async {
    await settingsLocalDataSource.saveAppMode(event.mode.name);
    emit(AppModeState(mode: event.mode));
  }

  Future<void> _onModeLoaded(
    AppModeLoaded event,
    Emitter<AppModeState> emit,
  ) async {
    final savedMode = await settingsLocalDataSource.getAppMode();
    final mode = AppMode.values.firstWhere(
      (m) => m.name == savedMode,
      orElse: () => AppMode.normal,
    );
    emit(AppModeState(mode: mode));
  }
}
