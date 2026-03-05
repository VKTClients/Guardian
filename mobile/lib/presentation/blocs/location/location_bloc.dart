import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:geolocator/geolocator.dart';

import '../../../core/services/location_service.dart';

part 'location_event.dart';
part 'location_state.dart';

class LocationBloc extends Bloc<LocationEvent, LocationState> {
  final LocationService locationService;
  StreamSubscription<Position>? _positionSubscription;

  LocationBloc({required this.locationService}) : super(LocationInitial()) {
    on<LocationStartTracking>(_onStartTracking);
    on<LocationStopTracking>(_onStopTracking);
    on<LocationUpdated>(_onLocationUpdated);
    on<LocationModeChanged>(_onModeChanged);
    on<LocationPermissionRequested>(_onPermissionRequested);
  }

  Future<void> _onStartTracking(
    LocationStartTracking event,
    Emitter<LocationState> emit,
  ) async {
    emit(LocationLoading());

    final hasPermission = await locationService.checkPermission();
    if (!hasPermission) {
      emit(const LocationError(message: 'Location permission not granted'));
      return;
    }

    await locationService.startTracking(event.mode);

    _positionSubscription?.cancel();
    _positionSubscription = locationService.positionStream.listen(
      (position) => add(LocationUpdated(position: position)),
    );

    final currentPosition = await locationService.getCurrentPosition();
    if (currentPosition != null) {
      emit(LocationTracking(
        position: currentPosition,
        mode: event.mode,
      ));
    }
  }

  Future<void> _onStopTracking(
    LocationStopTracking event,
    Emitter<LocationState> emit,
  ) async {
    await _positionSubscription?.cancel();
    _positionSubscription = null;
    await locationService.stopTracking();
    emit(LocationStopped());
  }

  void _onLocationUpdated(
    LocationUpdated event,
    Emitter<LocationState> emit,
  ) {
    final currentState = state;
    if (currentState is LocationTracking) {
      emit(LocationTracking(
        position: event.position,
        mode: currentState.mode,
      ));
    }
  }

  Future<void> _onModeChanged(
    LocationModeChanged event,
    Emitter<LocationState> emit,
  ) async {
    final currentState = state;
    if (currentState is LocationTracking) {
      locationService.setMode(event.mode);
      emit(LocationTracking(
        position: currentState.position,
        mode: event.mode,
      ));
    }
  }

  Future<void> _onPermissionRequested(
    LocationPermissionRequested event,
    Emitter<LocationState> emit,
  ) async {
    emit(LocationLoading());
    final hasPermission = await locationService.checkPermission();
    if (hasPermission) {
      emit(LocationPermissionGranted());
    } else {
      emit(const LocationError(message: 'Location permission denied'));
    }
  }

  @override
  Future<void> close() {
    _positionSubscription?.cancel();
    return super.close();
  }
}
