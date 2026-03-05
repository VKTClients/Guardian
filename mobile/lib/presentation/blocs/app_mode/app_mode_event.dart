part of 'app_mode_bloc.dart';

abstract class AppModeEvent extends Equatable {
  const AppModeEvent();

  @override
  List<Object?> get props => [];
}

class AppModeChanged extends AppModeEvent {
  final AppMode mode;

  const AppModeChanged({required this.mode});

  @override
  List<Object?> get props => [mode];
}

class AppModeLoaded extends AppModeEvent {}
