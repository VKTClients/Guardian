part of 'location_bloc.dart';

abstract class LocationState extends Equatable {
  const LocationState();

  @override
  List<Object?> get props => [];
}

class LocationInitial extends LocationState {}

class LocationLoading extends LocationState {}

class LocationPermissionGranted extends LocationState {}

class LocationTracking extends LocationState {
  final Position position;
  final LocationAccuracyMode mode;

  const LocationTracking({
    required this.position,
    required this.mode,
  });

  @override
  List<Object?> get props => [position, mode];
}

class LocationStopped extends LocationState {}

class LocationError extends LocationState {
  final String message;

  const LocationError({required this.message});

  @override
  List<Object?> get props => [message];
}
