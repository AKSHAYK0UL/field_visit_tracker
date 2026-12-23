class CacheException implements Exception {
  const CacheException(this.message);
  final String message;

  @override
  String toString() => 'CacheException: $message';
}

class NetworkException implements Exception {
  const NetworkException(this.message);
  final String message;

  @override
  String toString() => 'NetworkException: $message';
}

class InvalidVisitException implements Exception {
  const InvalidVisitException(this.message);
  final String message;

  @override
  String toString() => 'InvalidVisitException: $message';
}

class NoVisitsForDateException implements Exception {
  const NoVisitsForDateException(this.date);
  final DateTime date;

  @override
  String toString() => 'No visits found for ${date.toIso8601String()}';
}
