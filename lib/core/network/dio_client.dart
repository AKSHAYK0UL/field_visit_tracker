import 'package:dio/dio.dart';

class DioClient {
  DioClient({String baseUrl = 'https://api.example.invalid'})
      : dio = Dio(
          BaseOptions(
            baseUrl: baseUrl,
            connectTimeout: const Duration(seconds: 10),
            receiveTimeout: const Duration(seconds: 15),
            sendTimeout: const Duration(seconds: 15),
            headers: const {'Accept': 'application/json'},
          ),
        );

  final Dio dio;
}
