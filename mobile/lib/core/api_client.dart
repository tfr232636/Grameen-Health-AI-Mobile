import 'package:dio/dio.dart';
import 'api_config.dart';

class ApiClient {
  ApiClient() : dio = Dio(BaseOptions(
    baseUrl: ApiConfig.baseUrl,
    connectTimeout: const Duration(seconds: 12),
    receiveTimeout: const Duration(seconds: 12),
    headers: {'Accept': 'application/json'},
  ));

  final Dio dio;
}
