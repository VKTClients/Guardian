part of 'panic_bloc.dart';

abstract class PanicBlocEvent extends Equatable {
  const PanicBlocEvent();

  @override
  List<Object?> get props => [];
}

class PanicButtonPressed extends PanicBlocEvent {}

class PanicCountdownTick extends PanicBlocEvent {}

class PanicCancelled extends PanicBlocEvent {}

class PanicConfirmed extends PanicBlocEvent {}

class PanicResolved extends PanicBlocEvent {
  final String? notes;

  const PanicResolved({this.notes});

  @override
  List<Object?> get props => [notes];
}

class PanicStatusUpdated extends PanicBlocEvent {
  final PanicEvent panicEvent;
  final int? contactsNotified;
  final int? totalContacts;

  const PanicStatusUpdated({
    required this.panicEvent,
    this.contactsNotified,
    this.totalContacts,
  });

  @override
  List<Object?> get props => [panicEvent, contactsNotified, totalContacts];
}
