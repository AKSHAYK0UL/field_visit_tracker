import 'package:equatable/equatable.dart';

import '../../domain/entities/visit.dart';

abstract class VisitEvent extends Equatable {
  const VisitEvent();

  @override
  List<Object?> get props => [];
}

class VisitStarted extends VisitEvent {
  const VisitStarted();
}

class CreateVisitRequested extends VisitEvent {
  const CreateVisitRequested({
    required this.shopName,
    required this.outcome,
    this.note,
    this.photoPath,
  });

  final String shopName;
  final VisitOutcome outcome;
  final String? note;
  final String? photoPath;

  @override
  List<Object?> get props => [shopName, outcome, note, photoPath];
}

class SyncPendingRequested extends VisitEvent {
  const SyncPendingRequested();
}

class RetryFailedRequested extends VisitEvent {
  const RetryFailedRequested();
}

class SyncFailureModeChanged extends VisitEvent {
  const SyncFailureModeChanged(this.enabled);
  final bool enabled;

  @override
  List<Object?> get props => [enabled];
}

class ExportVisitsRequested extends VisitEvent {
  const ExportVisitsRequested(this.date);
  final DateTime date;

  @override
  List<Object?> get props => [date];
}

class VisitMessagesCleared extends VisitEvent {
  const VisitMessagesCleared();
}

class SelectedDateChanged extends VisitEvent {
  const SelectedDateChanged(this.date);
  final DateTime date;

  @override
  List<Object?> get props => [date];
}

class UpdateVisitRequested extends VisitEvent {
  const UpdateVisitRequested({
    required this.id,
    required this.shopName,
    required this.outcome,
    this.note,
    this.photoPath,
  });

  final String id;
  final String shopName;
  final VisitOutcome outcome;
  final String? note;
  final String? photoPath;

  @override
  List<Object?> get props => [id, shopName, outcome, note, photoPath];
}

class DeleteVisitRequested extends VisitEvent {
  const DeleteVisitRequested(this.id);
  final String id;

  @override
  List<Object?> get props => [id];
}

class VisitsUpdated extends VisitEvent {
  const VisitsUpdated(this.visits);
  final List<Visit> visits;

  @override
  List<Object?> get props => [visits];
}

class VisitsStreamFailed extends VisitEvent {
  const VisitsStreamFailed(this.message);
  final String message;

  @override
  List<Object?> get props => [message];
}
