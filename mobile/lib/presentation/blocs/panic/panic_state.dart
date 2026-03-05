part of 'panic_bloc.dart';

abstract class PanicState extends Equatable {
  const PanicState();

  @override
  List<Object?> get props => [];
}

class PanicIdle extends PanicState {}

class PanicCountdown extends PanicState {
  final int secondsRemaining;

  const PanicCountdown({required this.secondsRemaining});

  @override
  List<Object?> get props => [secondsRemaining];
}

class PanicActivating extends PanicState {}

class PanicSending extends PanicState {}

class PanicActive extends PanicState {
  final PanicEvent panicEvent;
  final int contactsNotified;
  final int totalContacts;

  const PanicActive({
    required this.panicEvent,
    required this.contactsNotified,
    required this.totalContacts,
  });

  @override
  List<Object?> get props => [panicEvent, contactsNotified, totalContacts];
}

class PanicResolving extends PanicState {}

class PanicResolvedState extends PanicState {
  final PanicEvent panicEvent;

  const PanicResolvedState({required this.panicEvent});

  @override
  List<Object?> get props => [panicEvent];
}

class PanicError extends PanicState {
  final String message;
  final bool canRetry;

  const PanicError({
    required this.message,
    this.canRetry = false,
  });

  @override
  List<Object?> get props => [message, canRetry];
}
