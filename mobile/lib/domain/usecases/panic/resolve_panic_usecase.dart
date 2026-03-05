import '../../repositories/panic_repository.dart';

class ResolvePanicUseCase {
  final PanicRepository _repository;

  ResolvePanicUseCase(this._repository);

  Future<void> call(String panicId, {String? notes}) async {
    if (panicId.isEmpty) {
      throw ArgumentError('Panic ID cannot be empty');
    }

    await _repository.resolvePanic(panicId, notes: notes);
  }
}
