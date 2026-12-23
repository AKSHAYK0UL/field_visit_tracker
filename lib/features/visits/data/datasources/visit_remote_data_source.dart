import 'package:dio/dio.dart';
import 'package:retrofit/http.dart';

import '../../../../core/error/exceptions.dart';
import '../models/visit_model.dart';

part 'visit_api.g.dart';

@RestApi()
abstract class VisitApi {
  factory VisitApi(Dio dio, {String? baseUrl}) = _VisitApi;

  @POST('/visits')
  Future<void> upsertVisit(@Body() Map<String, dynamic> body);
}

abstract interface class VisitRemoteDataSource {
  Future<void> syncVisit(VisitModel visit);
}

abstract interface class SyncFailureController {
  bool get failureModeEnabled;
  void setFailureMode(bool enabled);
}

// Deterministic fake API used by default so the app is usable without a backend.
// A visit UUID is the remote idempotency key.
class FakeVisitRemoteDataSource
    implements VisitRemoteDataSource, SyncFailureController {
  final Set<String> _acceptedVisitIds = <String>{};
  final List<String> _attemptedVisitIds = <String>[];
  bool _failureModeEnabled = false;

  Set<String> get acceptedVisitIds => Set<String>.unmodifiable(_acceptedVisitIds);
  List<String> get attemptedVisitIds => List<String>.unmodifiable(_attemptedVisitIds);

  @override
  bool get failureModeEnabled => _failureModeEnabled;

  @override
  void setFailureMode(bool enabled) => _failureModeEnabled = enabled;

  @override
  Future<void> syncVisit(VisitModel visit) async {
    _attemptedVisitIds.add(visit.id);
    await Future<void>.delayed(const Duration(milliseconds: 350));
    if (_failureModeEnabled) {
      throw const NetworkException('Simulated network unavailable.');
    }
    // A set makes repeated requests for the same UUID idempotent.
    _acceptedVisitIds.add(visit.id);
  }
}

class RetrofitVisitRemoteDataSource implements VisitRemoteDataSource {
  const RetrofitVisitRemoteDataSource(this._api);
  final VisitApi _api;

  @override
  Future<void> syncVisit(VisitModel visit) async {
    try {
      await _api.upsertVisit({
        'id': visit.id,
        'shop_name': visit.shopName,
        'outcome': visit.outcome.name,
        'note': visit.note,
        'created_at': visit.createdAt.toIso8601String(),
      });
    } on DioException catch (error) {
      throw NetworkException(error.message ?? 'Remote synchronization failed.');
    }
  }
}
