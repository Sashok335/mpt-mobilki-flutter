import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:get_it/get_it.dart';
import 'package:pretty_dio_logger/pretty_dio_logger.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'city_storage.dart';
import 'cubit/weather_cubit.dart';
import 'network/auth_interceptor.dart';
import 'network/weather_service.dart';

final services = GetIt.instance;

void setupDependencies() {
  services.registerSingleton<ApiConfig>(ApiConfig());
  services.registerLazySingleton<Dio>(() {
    final dio = Dio(
      BaseOptions(
        baseUrl: 'https://api.api-ninjas.com/v1/',
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
      ),
    );
    dio.interceptors.add(AuthInterceptor(services<ApiConfig>()));
    dio.interceptors.add(
      PrettyDioLogger(
        requestHeader: false,
        responseBody: true,
        enabled: kDebugMode,
      ),
    );
    return dio;
  });
  services.registerLazySingleton<WeatherService>(
    () => WeatherService(services<Dio>()),
  );
  services.registerLazySingleton<CityStorage>(
    () => CityStorage(SharedPreferencesAsync()),
  );
  services.registerFactory<WeatherCubit>(
    () => WeatherCubit(services<WeatherService>(), services<CityStorage>()),
  );
}
