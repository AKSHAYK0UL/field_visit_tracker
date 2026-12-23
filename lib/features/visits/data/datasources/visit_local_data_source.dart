import 'dart:async';

import 'package:sqflite/sqflite.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/database/database_helper.dart';
import '../../../../core/error/exceptions.dart';
import '../../domain/entities/visit.dart';
import '../models/visit_model.dart';

abstract interface class VisitLocalDataSource {
  Stream<List<VisitModel>> watchVisitsForDate(DateTime date);
  Future<List<VisitModel>> getVisitsForDate(DateTime date);
  Future<VisitModel?> getVisitById(String id);
  Future<List<VisitModel>> getVisitsWithStatuses(Set<SyncStatus> statuses);
  Future<void> insertVisit(VisitModel visit);
  Future<void> updateVisit(VisitModel visit);
  Future<void> deleteVisit(String id);
  Future<void> updateSyncStatus({
    required String id,
    required SyncStatus status,
    DateTime? syncedAt,
  });
}

class SqliteVisitLocalDataSource implements VisitLocalDataSource {
  SqliteVisitLocalDataSource(this._databaseHelper);
  final DatabaseHelper _databaseHelper;
  final StreamController<void> _changes = StreamController<void>.broadcast();

  @override
  Stream<List<VisitModel>> watchVisitsForDate(DateTime date) {
    late final StreamController<List<VisitModel>> controller;
    StreamSubscription<void>? subscription;

    Future<void> refresh() async {
      try {
        if (!controller.isClosed) {
          controller.add(await getVisitsForDate(date));
        }
      } catch (error, stackTrace) {
        if (!controller.isClosed) controller.addError(error, stackTrace);
      }
    }

    controller = StreamController<List<VisitModel>>(
      onListen: () {
        // Subscribe before the initial read so a write cannot fall into a gap.
        subscription = _changes.stream.listen((_) => unawaited(refresh()));
        unawaited(refresh());
      },
      onCancel: () async {
        await subscription?.cancel();
      },
    );
    return controller.stream;
  }

  @override
  Future<List<VisitModel>> getVisitsForDate(DateTime date) async {
    try {
      final db = await _databaseHelper.database;
      final start = DateTime(date.year, date.month, date.day);
      final end = start.add(const Duration(days: 1));
      final rows = await db.query(
        AppConstants.visitsTable,
        where: 'created_at >= ? AND created_at < ?',
        whereArgs: [start.toIso8601String(), end.toIso8601String()],
        orderBy: 'created_at DESC',
      );
      return rows.map(VisitModel.fromMap).toList(growable: false);
    } on DatabaseException catch (error) {
      throw CacheException('Unable to read visits: $error');
    }
  }

  @override
  Future<VisitModel?> getVisitById(String id) async {
    try {
      final db = await _databaseHelper.database;
      final rows = await db.query(
        AppConstants.visitsTable,
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );
      return rows.isEmpty ? null : VisitModel.fromMap(rows.first);
    } on DatabaseException catch (error) {
      throw CacheException('Unable to load visit: $error');
    }
  }

  @override
  Future<List<VisitModel>> getVisitsWithStatuses(Set<SyncStatus> statuses) async {
    if (statuses.isEmpty) return const [];
    try {
      final db = await _databaseHelper.database;
      final placeholders = List.filled(statuses.length, '?').join(', ');
      final rows = await db.query(
        AppConstants.visitsTable,
        where: 'sync_status IN ($placeholders)',
        whereArgs: statuses.map((status) => status.name).toList(),
        orderBy: 'created_at ASC',
      );
      return rows.map(VisitModel.fromMap).toList(growable: false);
    } on DatabaseException catch (error) {
      throw CacheException('Unable to load visits for synchronization: $error');
    }
  }

  @override
  Future<void> insertVisit(VisitModel visit) async {
    try {
      final db = await _databaseHelper.database;
      await db.insert(
        AppConstants.visitsTable,
        visit.toMap(),
        conflictAlgorithm: ConflictAlgorithm.abort,
      );
      _changes.add(null);
    } on DatabaseException catch (error) {
      throw CacheException('Unable to save visit locally: $error');
    }
  }

  @override
  Future<void> updateVisit(VisitModel visit) async {
    try {
      final db = await _databaseHelper.database;
      await db.update(
        AppConstants.visitsTable,
        visit.toMap(),
        where: 'id = ?',
        whereArgs: [visit.id],
      );
      _changes.add(null);
    } on DatabaseException catch (error) {
      throw CacheException('Unable to update visit: $error');
    }
  }

  @override
  Future<void> deleteVisit(String id) async {
    try {
      final db = await _databaseHelper.database;
      await db.delete(
        AppConstants.visitsTable,
        where: 'id = ?',
        whereArgs: [id],
      );
      _changes.add(null);
    } on DatabaseException catch (error) {
      throw CacheException('Unable to delete visit: $error');
    }
  }

  @override
  Future<void> updateSyncStatus({
    required String id,
    required SyncStatus status,
    DateTime? syncedAt,
  }) async {
    try {
      final db = await _databaseHelper.database;
      await db.update(
        AppConstants.visitsTable,
        {
          'sync_status': status.name,
          'synced_at': syncedAt?.toIso8601String(),
        },
        where: 'id = ?',
        whereArgs: [id],
      );
      _changes.add(null);
    } on DatabaseException catch (error) {
      throw CacheException('Unable to update synchronization status: $error');
    }
  }
}
