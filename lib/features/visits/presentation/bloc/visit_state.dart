import 'package:equatable/equatable.dart';

import '../../domain/entities/visit.dart';

class VisitState extends Equatable {
  VisitState({
    DateTime? selectedDate,
    this.visits = const [],
    this.isLoading = false,
    this.isSaving = false,
    this.isSyncing = false,
    this.isExporting = false,
    this.syncFailureMode = false,
    this.saveCompleted = false,
    this.exportedFilePath,
    this.exportHadNoVisits = false,
    this.errorMessage,
    this.noticeMessage,
  }) : selectedDate = selectedDate ?? _today();

  static DateTime _today() {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  final DateTime selectedDate;
  final List<Visit> visits;
  final bool isLoading;
  final bool isSaving;
  final bool isSyncing;
  final bool isExporting;
  final bool syncFailureMode;
  final bool saveCompleted;
  final String? exportedFilePath;
  final bool exportHadNoVisits;
  final String? errorMessage;
  final String? noticeMessage;

  VisitState copyWith({
    DateTime? selectedDate,
    List<Visit>? visits,
    bool? isLoading,
    bool? isSaving,
    bool? isSyncing,
    bool? isExporting,
    bool? syncFailureMode,
    bool? saveCompleted,
    String? exportedFilePath,
    bool clearExportedFilePath = false,
    bool? exportHadNoVisits,
    String? errorMessage,
    bool clearErrorMessage = false,
    String? noticeMessage,
    bool clearNoticeMessage = false,
  }) {
    return VisitState(
      selectedDate: selectedDate ?? this.selectedDate,
      visits: visits ?? this.visits,
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      isSyncing: isSyncing ?? this.isSyncing,
      isExporting: isExporting ?? this.isExporting,
      syncFailureMode: syncFailureMode ?? this.syncFailureMode,
      saveCompleted: saveCompleted ?? this.saveCompleted,
      exportedFilePath: clearExportedFilePath
          ? null
          : exportedFilePath ?? this.exportedFilePath,
      exportHadNoVisits: exportHadNoVisits ?? this.exportHadNoVisits,
      errorMessage: clearErrorMessage ? null : errorMessage ?? this.errorMessage,
      noticeMessage:
          clearNoticeMessage ? null : noticeMessage ?? this.noticeMessage,
    );
  }

  @override
  List<Object?> get props => [
        selectedDate,
        visits,
        isLoading,
        isSaving,
        isSyncing,
        isExporting,
        syncFailureMode,
        saveCompleted,
        exportedFilePath,
        exportHadNoVisits,
        errorMessage,
        noticeMessage,
      ];
}
