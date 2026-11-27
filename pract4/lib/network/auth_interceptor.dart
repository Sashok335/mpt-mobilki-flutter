import 'package:dio/dio.dart';

import '../api_key.dart';

class ApiConfig {
  String apiKey;
  ApiConfig({this.apiKey = apiNinjasKey});
}

class AuthInterceptor extends Interceptor {
  final ApiConfig config;
  AuthInterceptor(this.config);

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (config.apiKey.trim().isEmpty) {
      handler.reject(
        DioException(
          requestOptions: options,
          error: 'Добавьте API-ключ в lib/api_key.dart и перезапустите приложение.',
        ),
      );
      return;
    }
    options.headers['X-Api-Key'] = config.apiKey.trim();
    handler.next(options);
  }
}
