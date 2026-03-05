part of 'location_bloc.dart';

abstract class LocationEvent extends Equatable {
  const LocationEvent();

  @override
  List<Object?> get props => [];
}

class LocationStartTracking extends LocationEvent {
  final LocationAccuracyMode mode;

  const LocationStartTracking({
    this.mode = LocationAccuracyMode.balanced,
  });

  @override
  List<Object?> get props => [mode];
}

class LocationStopTracking extends LocationEvent {}

class LocationUpdated extends LocationEvent {
  final Position position;

  const LocationUpdated({required this.position});

  @override
  List<Object?> get props => [position];
}

class LocationModeChanged extends LocationEvent {
  final LocationAccuracyMode mode;

  const LocationModeChanged({required this.mode});

  @override
  List<Object?> get props => [mode];
}

class LocationPermissionRequested extends LocationEvent {}
