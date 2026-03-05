import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:vibration/vibration.dart';

import '../../../domain/entities/panic_event.dart';
import '../../../domain/usecases/panic/trigger_panic_usecase.dart';
import '../../../domain/usecases/panic/resolve_panic_usecase.dart';
import '../../../core/services/location_service.dart';
import '../../../core/services/background_service.dart';
import '../../../core/constants/app_constants.dart';

part 'panic_event.dart';
part 'panic_state.dart';

class PanicBloc extends Bloc<PanicBlocEvent, PanicState> {
  final TriggerPanicUseCase triggerPanicUseCase;
  final ResolvePanicUseCase resolvePanicUseCase;
  final LocationService locationService;

  Timer? _countdownTimer;
  int _countdownSeconds = 3;

  PanicBloc({
    required this.triggerPanicUseCase,
    required this.resolvePanicUseCase,
    required this.locationService,
  }) : super(PanicIdle()) {
    on<PanicButtonPressed>(_onPanicButtonPressed);
    on<PanicCountdownTick>(_onCountdownTick);
    on<PanicCancelled>(_onPanicCancelled);
    on<PanicConfirmed>(_onPanicConfirmed);
    on<PanicResolved>(_onPanicResolved);
    on<PanicStatusUpdated>(_onPanicStatusUpdated);
  }

  Future<void> _onPanicButtonPressed(
    PanicButtonPressed event,
    Emitter<PanicState> emit,
  ) async {
    // Start countdown
    _countdownSeconds = AppConstants.panicCountdownDuration.inSeconds;
    emit(PanicCountdown(secondsRemaining: _countdownSeconds));

    // Haptic feedback
    if (await Vibration.hasVibrator() ?? false) {
      Vibration.vibrate(duration: 100);
    }

    // Start countdown timer
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(
      const Duration(seconds: 1),
      (timer) {
        add(PanicCountdownTick());
      },
    );
  }

  void _onCountdownTick(
    PanicCountdownTick event,
    Emitter<PanicState> emit,
  ) {
    _countdownSeconds--;

    if (_countdownSeconds <= 0) {
      _countdownTimer?.cancel();
      add(PanicConfirmed());
    } else {
      emit(PanicCountdown(secondsRemaining: _countdownSeconds));
      // Haptic pulse each second
      Vibration.vibrate(duration: 50);
    }
  }

  void _onPanicCancelled(
    PanicCancelled event,
    Emitter<PanicState> emit,
  ) {
    _countdownTimer?.cancel();
    emit(PanicIdle());
  }

  Future<void> _onPanicConfirmed(
    PanicConfirmed event,
    Emitter<PanicState> emit,
  ) async {
    emit(PanicActivating());

    try {
      // Strong haptic feedback
      if (await Vibration.hasVibrator() ?? false) {
        Vibration.vibrate(duration: 500, amplitude: 255);
      }

      // Get current location
      final position = await locationService.getCurrentPosition();

      if (position == null) {
        emit(const PanicError(
          message: 'Could not get location. Using last known position.',
          canRetry: true,
        ));
        return;
      }

      // Start foreground service for continuous tracking
      await BackgroundService.startForegroundService();
      await BackgroundService.startPanicTracking();

      emit(PanicSending());

      // Trigger panic
      final panicEvent = await triggerPanicUseCase(
        latitude: position.latitude,
        longitude: position.longitude,
        accuracy: position.accuracy,
        batteryLevel: null, // TODO: Get battery level
      );

      emit(PanicActive(
        panicEvent: panicEvent,
        contactsNotified: 0,
        totalContacts: 0,
      ));
    } catch (e) {
      emit(PanicError(
        message: 'Failed to send panic: ${e.toString()}',
        canRetry: true,
      ));
    }
  }

  Future<void> _onPanicResolved(
    PanicResolved event,
    Emitter<PanicState> emit,
  ) async {
    final currentState = state;
    if (currentState is! PanicActive) return;

    emit(PanicResolving());

    try {
      await resolvePanicUseCase(
        currentState.panicEvent.id,
        notes: event.notes,
      );

      // Stop foreground service
      await BackgroundService.stopForegroundService();

      emit(PanicResolvedState(panicEvent: currentState.panicEvent));

      // Return to idle after brief delay
      await Future.delayed(const Duration(seconds: 2));
      emit(PanicIdle());
    } catch (e) {
      emit(PanicError(
        message: 'Failed to resolve panic: ${e.toString()}',
        canRetry: true,
      ));
    }
  }

  void _onPanicStatusUpdated(
    PanicStatusUpdated event,
    Emitter<PanicState> emit,
  ) {
    final currentState = state;
    if (currentState is PanicActive) {
      emit(PanicActive(
        panicEvent: event.panicEvent,
        contactsNotified: event.contactsNotified ?? currentState.contactsNotified,
        totalContacts: event.totalContacts ?? currentState.totalContacts,
      ));
    }
  }

  @override
  Future<void> close() {
    _countdownTimer?.cancel();
    return super.close();
  }
}
