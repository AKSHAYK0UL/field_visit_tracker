import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:logger/logger.dart';

import 'package:field_visit_tracker/features/visits/data/datasources/visit_local_data_source.dart';
import 'package:field_visit_tracker/features/visits/data/datasources/visit_remote_data_source.dart';
import 'package:field_visit_tracker/features/visits/data/models/visit_model.dart';
import 'package:field_visit_tracker/features/visits/data/repositories/visit_repository_impl.dart';
import 'package:field_visit_tracker/features/visits/data/services/pdf_report_generator.dart';
import 'package:field_visit_tracker/features/visits/domain/entities/visit.dart';

void main() {
  late _MemoryVisitLocalDataSource local;
  late FakeVisitRemoteDataSource remote;
  late VisitRepositoryImpl repository;

  setUp(() {
    local = _MemoryVisitLocalDataSource();
    remote = FakeVisitRemoteDataSource();
    repository = VisitRepositoryImpl(
      localDataSource: local,
      remoteDataSource: remote,
      pdfReportGenerator: PdfReportGenerator(),
      logger: Logger(level: Level.off),
    );
  });

  tearDown(() => local.dispose());

  test('creates a visit locally as pending without calling the remote API', () async {
    remote.setFailureMode(true);
    final visit = await repository.createVisit(
      shopName: ' Corner Shop ',
      outcome: VisitOutcome.successful,
      note: '  Order confirmed  ',
    );

    expect(visit.shopName, 'Corner Shop');
    expect(visit.note, 'Order confirmed');
    expect(visit.syncStatus, SyncStatus.pending);
    expect(local.rows, hasLength(1));
    expect(local.rows.values.single.syncStatus, SyncStatus.pending);
    expect(remote.attemptedVisitIds, isEmpty);
  });

  test('keeps a visit after failed sync and retries it without duplicating it', () async {
    final created = await repository.createVisit(
      shopName: 'ABC Store',
      outcome: VisitOutcome.successful,
    );
    remote.setFailureMode(true);

    final failedSummary = await repository.syncPendingVisits();

    expect(failedSummary.failed, 1);
    expect(local.rows, hasLength(1));
    expect(local.rows[created.id]!.syncStatus, SyncStatus.failed);
    expect(remote.attemptedVisitIds, [created.id]);

    remote.setFailureMode(false);
    final retrySummary = await repository.retryFailedVisits();

    expect(retrySummary.synced, 1);
    expect(retrySummary.failed, 0);
    expect(local.rows, hasLength(1));
    expect(local.rows[created.id]!.syncStatus, SyncStatus.synced);
    expect(local.rows[created.id]!.id, created.id);
    expect(remote.attemptedVisitIds, [created.id, created.id]);
    expect(remote.acceptedVisitIds, {created.id});
  });

  test('syncing an empty local queue is a no-op', () async {
    final summary = await repository.syncPendingVisits();
    expect(summary.synced, 0);
    expect(summary.failed, 0);
  });
}

class _MemoryVisitLocalDataSource implements VisitLocalDataSource {
  final Map<String, VisitModel> rows = {};
  final StreamController<void> _changes = StreamController<void>.broadcast();

  void dispose() => _changes.close();

  @override
  Future<void> insertVisit(VisitModel visit) async {
    if (rows.containsKey(visit.id)) throw StateError('Duplicate visit ID');
    rows[visit.id] = visit;
    _changes.add(null);
  }

  @override
  Future<void> updateVisit(VisitModel visit) async {
    rows[visit.id] = visit;
    _changes.add(null);
  }

  @override
  Future<void> deleteVisit(String id) async {
    rows.remove(id);
    _changes.add(null);
  }

  @override
  Future<VisitModel?> getVisitById(String id) async => rows[id];

  @override
  Future<List<VisitModel>> getVisitsForDate(DateTime date) async {
    return rows.values
        .where((visit) =>
            visit.createdAt.year == date.year &&
            visit.createdAt.month == date.month &&
            visit.createdAt.day == date.day)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Future<List<VisitModel>> getVisitsWithStatuses(Set<SyncStatus> statuses) async {
    return rows.values.where((visit) => statuses.contains(visit.syncStatus)).toList();
  }

  @override
  Future<void> updateSyncStatus({
    required String id,
    required SyncStatus status,
    DateTime? syncedAt,
  }) async {
    final visit = rows[id]!;
    rows[id] = VisitModel(
      id: visit.id,
      shopName: visit.shopName,
      outcome: visit.outcome,
      note: visit.note,
      createdAt: visit.createdAt,
      syncStatus: status,
      syncedAt: syncedAt,
    );
    _changes.add(null);
  }

  @override
  Stream<List<VisitModel>> watchVisitsForDate(DateTime date) async* {
    yield await getVisitsForDate(date);
    yield* _changes.stream.asyncMap((_) => getVisitsForDate(date));
  }
}
