// GENERATED CODE - do not modify by hand.
// This compact generated implementation is kept in source control so the app
// can compile without requiring code generation before the first run.

part of 'visit_remote_data_source.dart';

class _VisitApi implements VisitApi {
  _VisitApi(this._dio, {String? baseUrl}) : _baseUrl = baseUrl;

  final Dio _dio;
  final String? _baseUrl;

  @override
  Future<void> upsertVisit(Map<String, dynamic> body) async {
    final request = Options(method: 'POST').compose(
      _dio.options,
      '/visits',
      data: body,
    ).copyWith(baseUrl: _baseUrl ?? _dio.options.baseUrl);
    await _dio.fetch<void>(request);
  }
}
