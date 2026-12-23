import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:logger/logger.dart';

import '../../../../core/error/exceptions.dart';
import '../../domain/usecases/create_visit.dart';
import '../../domain/usecases/delete_visit.dart';
import '../../domain/usecases/export_visits_by_date.dart';
import '../../domain/usecases/get_today_visits.dart';
import '../../domain/usecases/retry_failed_visits.dart';
import '../../domain/usecases/set_sync_failure_mode.dart';
import '../../domain/usecases/sync_pending_visits.dart';
import '../../domain/usecases/update_visit.dart';
import 'visit_event.dart';
import 'visit_state.dart';

class VisitBloc extends Bloc<VisitEvent, VisitState> {
  VisitBloc({
    required GetTodayVisits getTodayVisits,
    required CreateVisit createVisit,
    required UpdateVisit updateVisit,
    required DeleteVisit deleteVisit,
    required SyncPendingVisits syncPendingVisits,
    required RetryFailedVisits retryFailedVisits,
    required SetSyncFailureMode setSyncFailureMode,
    required ExportVisitsByDate exportVisitsByDate,
    required Logger logger,
  })  : _getTodayVisits = getTodayVisits,
        _createVisit = createVisit,
        _updateVisit = updateVisit,
        _deleteVisit = deleteVisit,
        _syncPendingVisits = syncPendingVisits,
        _retryFailedVisits = retryFailedVisits,
        _setSyncFailureMode = setSyncFailureMode,
        _exportVisitsByDate = exportVisitsByDate,
        _logger = logger,
        super(VisitState()) {
    on<VisitStarted>(_onStarted);
    on<SelectedDateChanged>(_onSelectedDateChanged);
    on<VisitsUpdated>((event, emit) => emit(state.copyWith(
          visits: event.visits,
          isLoading: false,
          clearErrorMessage: true,
        )));
    on<VisitsStreamFailed>((event, emit) => emit(state.copyWith(
          isLoading: false,
          errorMessage: event.message,
        )));
    on<CreateVisitRequested>(_onCreateVisit);
    on<UpdateVisitRequested>(_onUpdateVisit);
    on<DeleteVisitRequested>(_onDeleteVisit);
    on<SyncPendingRequested>(_onSyncPending);
    on<RetryFailedRequested>(_onRetryFailed);
    on<SyncFailureModeChanged>(_onSyncFailureModeChanged);
    on<ExportVisitsRequested>(_onExportVisits);
    on<VisitMessagesCleared>((event, emit) => emit(state.copyWith(
          saveCompleted: false,
          clearErrorMessage: true,
          clearNoticeMessage: true,
          clearExportedFilePath: true,
          exportHadNoVisits: false,
        )));
  }

  final GetTodayVisits _getTodayVisits;
  final CreateVisit _createVisit;
  final UpdateVisit _updateVisit;
  final DeleteVisit _deleteVisit;
  final SyncPendingVisits _syncPendingVisits;
  final RetryFailedVisits _retryFailedVisits;
  final SetSyncFailureMode _setSyncFailureMode;
  final ExportVisitsByDate _exportVisitsByDate;
  final Logger _logger;
  StreamSubscription<dynamic>? _visitsSubscription;
  bool _syncAgainRequested = false;
  bool _retryAgainRequested = false;

  Future<void> _onStarted(VisitStarted event, Emitter<VisitState> emit) async {
    emit(state.copyWith(isLoading: true, clearErrorMessage: true));
    await _subscribeToDate(state.selectedDate);
    add(const SyncPendingRequested());
  }

  Future<void> _onSelectedDateChanged(
    SelectedDateChanged event,
    Emitter<VisitState> emit,
  ) async {
    final date = DateTime(event.date.year, event.date.month, event.date.day);
    emit(state.copyWith(selectedDate: date, isLoading: true, visits: []));
    await _subscribeToDate(date);
  }

  Future<void> _subscribeToDate(DateTime date) async {
    await _visitsSubscription?.cancel();
    _visitsSubscription = _getTodayVisits(date).listen(
      (visits) => add(VisitsUpdated(visits)),
      onError: (Object error, StackTrace stackTrace) {
        _logger.e('Visits stream failed.', error: error, stackTrace: stackTrace);
        add(VisitsStreamFailed('Could not load visits. Please try again.'));
      },
    );
  }

  Future<void> _onCreateVisit(
    CreateVisitRequested event,
    Emitter<VisitState> emit,
  ) async {
    emit(state.copyWith(
      isSaving: true,
      saveCompleted: false,
      clearErrorMessage: true,
      clearNoticeMessage: true,
    ));
    try {
      await _createVisit(
        shopName: event.shopName,
        outcome: event.outcome,
        note: event.note,
        photoPath: event.photoPath,
      );
      emit(state.copyWith(isSaving: false, saveCompleted: true));
      add(const SyncPendingRequested());
    } catch (error, stackTrace) {
      _logger.e('Unable to save visit.', error: error, stackTrace: stackTrace);
      emit(state.copyWith(
        isSaving: false,
        saveCompleted: false,
        errorMessage: error is InvalidVisitException
            ? error.message
            : 'Could not save this visit locally. Please try again.',
      ));
    }
  }

  Future<void> _onUpdateVisit(
    UpdateVisitRequested event,
    Emitter<VisitState> emit,
  ) async {
    emit(state.copyWith(
      isSaving: true,
      saveCompleted: false,
      clearErrorMessage: true,
      clearNoticeMessage: true,
    ));
    try {
      await _updateVisit(
        id: event.id,
        shopName: event.shopName,
        outcome: event.outcome,
        note: event.note,
        photoPath: event.photoPath,
      );
      emit(state.copyWith(isSaving: false, saveCompleted: true));
      add(const SyncPendingRequested());
    } catch (error, stackTrace) {
      _logger.e('Unable to update visit.', error: error, stackTrace: stackTrace);
      emit(state.copyWith(
        isSaving: false,
        saveCompleted: false,
        errorMessage: error is InvalidVisitException
            ? error.message
            : 'Could not update this visit. Please try again.',
      ));
    }
  }

  Future<void> _onDeleteVisit(
    DeleteVisitRequested event,
    Emitter<VisitState> emit,
  ) async {
    try {
      await _deleteVisit(event.id);
      emit(state.copyWith(noticeMessage: 'Visit deleted.'));
    } catch (error, stackTrace) {
      _logger.e('Unable to delete visit.', error: error, stackTrace: stackTrace);
      emit(state.copyWith(errorMessage: 'Could not delete this visit. Please try again.'));
    }
  }

  Future<void> _onSyncPending(
    SyncPendingRequested event,
    Emitter<VisitState> emit,
  ) async {
    if (state.isSyncing) {
      _syncAgainRequested = true;
      return;
    }
    emit(state.copyWith(isSyncing: true, clearErrorMessage: true));
    try {
      final summary = await _syncPendingVisits();
      emit(state.copyWith(
        isSyncing: false,
        noticeMessage: summary.synced > 0
            ? '${summary.synced} visit(s) synced.'
            : state.noticeMessage,
      ));
      _scheduleQueuedSync();
    } catch (error, stackTrace) {
      _logger.e('Pending visit synchronization failed.',
          error: error, stackTrace: stackTrace);
      emit(state.copyWith(
        isSyncing: false,
        errorMessage: 'Sync could not run. Your local visits are safe.',
      ));
      _scheduleQueuedSync();
    }
  }

  Future<void> _onRetryFailed(
    RetryFailedRequested event,
    Emitter<VisitState> emit,
  ) async {
    if (state.isSyncing) {
      _retryAgainRequested = true;
      return;
    }
    emit(state.copyWith(isSyncing: true, clearErrorMessage: true));
    try {
      final summary = await _retryFailedVisits();
      final message = summary.failed > 0
          ? '${summary.synced} synced, ${summary.failed} still failed.'
          : summary.synced > 0
              ? '${summary.synced} visit(s) synced successfully.'
              : 'No visits need synchronization.';
      emit(state.copyWith(isSyncing: false, noticeMessage: message));
      _scheduleQueuedSync();
    } catch (error, stackTrace) {
      _logger.e('Retry synchronization failed.',
          error: error, stackTrace: stackTrace);
      emit(state.copyWith(
        isSyncing: false,
        errorMessage: 'Retry failed. Your local visits have been kept.',
      ));
      _scheduleQueuedSync();
    }
  }

  void _scheduleQueuedSync() {
    if (_retryAgainRequested) {
      _retryAgainRequested = false;
      _syncAgainRequested = false;
      add(const RetryFailedRequested());
    } else if (_syncAgainRequested) {
      _syncAgainRequested = false;
      add(const SyncPendingRequested());
    }
  }

  Future<void> _onSyncFailureModeChanged(
    SyncFailureModeChanged event,
    Emitter<VisitState> emit,
  ) async {
    try {
      await _setSyncFailureMode(event.enabled);
      emit(state.copyWith(
        syncFailureMode: event.enabled,
        noticeMessage: event.enabled
            ? 'Demo mode: sync requests will fail.'
            : 'Demo mode: sync requests can succeed.',
      ));
    } catch (error, stackTrace) {
      _logger.e('Unable to change sync simulation mode.',
          error: error, stackTrace: stackTrace);
      emit(state.copyWith(errorMessage: 'Could not change sync simulation mode.'));
    }
  }

  Future<void> _onExportVisits(
    ExportVisitsRequested event,
    Emitter<VisitState> emit,
  ) async {
    emit(state.copyWith(
      isExporting: true,
      exportHadNoVisits: false,
      clearExportedFilePath: true,
      clearErrorMessage: true,
      clearNoticeMessage: true,
    ));
    try {
      final filePath = await _exportVisitsByDate(event.date);
      emit(state.copyWith(
        isExporting: false,
        exportedFilePath: filePath,
        noticeMessage: 'PDF report created successfully.',
      ));
    } on NoVisitsForDateException {
      emit(state.copyWith(
        isExporting: false,
        exportHadNoVisits: true,
        noticeMessage: 'No visits were recorded on that date.',
      ));
    } catch (error, stackTrace) {
      _logger.e('CSV export failed.', error: error, stackTrace: stackTrace);
      emit(state.copyWith(
        isExporting: false,
        errorMessage: 'CSV export failed. Please try again.',
      ));
    }
  }

  @override
  Future<void> close() async {
    await _visitsSubscription?.cancel();
    await super.close();
  }
}
