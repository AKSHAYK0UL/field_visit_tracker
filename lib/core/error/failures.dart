import 'package:equatable/equatable.dart';

abstract class AppFailure extends Equatable {
  const AppFailure(this.message);
  final String message;

  @override
  List<Object?> get props => [message];
}

class CacheFailure extends AppFailure {
  const CacheFailure(super.message);
}

class NetworkFailure extends AppFailure {
  const NetworkFailure(super.message);
}

class ValidationFailure extends AppFailure {
  const ValidationFailure(super.message);
}

class UnexpectedFailure extends AppFailure {
  const UnexpectedFailure(super.message);
}
