part of 'app_mode_bloc.dart';

class AppModeState extends Equatable {
  final AppMode mode;

  const AppModeState({required this.mode});

  bool get isDrivingMode => mode == AppMode.driving;
  bool get isCommutingMode => mode == AppMode.commuting;
  bool get isNormalMode => mode == AppMode.normal;

  @override
  List<Object?> get props => [mode];
}
