import 'package:dio/dio.dart';

import '../models.dart';

class WeatherService {
  final Dio dio;
  WeatherService(this.dio);

  Future<List<City>> searchCities(String query) async {
    final response = await dio.get<List<dynamic>>(
      'geocoding',
      queryParameters: {'city': query},
    );
    return (response.data ?? [])
        .map((item) => City.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
  }

  Future<Weather> fetchWeather(City city) async {
    final response = await dio.get<Map<String, dynamic>>(
      'weather',
      queryParameters: {'lat': city.latitude, 'lon': city.longitude},
    );
    return Weather.fromJson(response.data!);
  }
}

String networkError(Object error) {
  if (error is! DioException) return 'Не удалось обработать ответ сервера.';
  if (error.error is String) return error.error as String;
  switch (error.response?.statusCode) {
    case 400:
      return 'Проверьте название города и повторите поиск.';
    case 401:
    case 403:
      return 'Проверьте API-ключ и доступ к API Ninjas.';
    case 429:
      return 'Лимит запросов исчерпан. Попробуйте позже.';
  }
  if (error.type == DioExceptionType.connectionTimeout ||
      error.type == DioExceptionType.receiveTimeout ||
      error.type == DioExceptionType.sendTimeout) {
    return 'Сервер долго отвечает. Попробуйте ещё раз.';
  }
  if (error.type == DioExceptionType.connectionError) {
    return 'Нет соединения. Проверьте интернет и повторите запрос.';
  }
  return 'Ошибка сервера. Попробуйте ещё раз.';
}
