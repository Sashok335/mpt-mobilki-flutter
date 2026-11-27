import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:weather_app/city_storage.dart';
import 'package:weather_app/cubit/weather_cubit.dart';
import 'package:weather_app/dependencies.dart';
import 'package:weather_app/main.dart';
import 'package:weather_app/models.dart';
import 'package:weather_app/network/auth_interceptor.dart';
import 'package:weather_app/network/weather_service.dart';

const city = City(
  name: 'Москва',
  country: 'RU',
  region: 'Москва',
  latitude: 55.75,
  longitude: 37.62,
);
const weatherJson = {
  'temp': -3,
  'feels_like': -7,
  'humidity': 80,
  'wind_speed': 3.5,
  'cloud_pct': 90,
  'weather': 'Snow',
};

class MemoryPreferences implements SharedPreferencesAsync {
  final data = <String, List<String>>{};
  @override
  Future<List<String>?> getStringList(String key) async => data[key];
  @override
  Future<void> setStringList(String key, List<String> value) async {
    data[key] = List.of(value);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class TestAdapter implements HttpClientAdapter {
  final Future<ResponseBody> Function(RequestOptions) respond;
  final requests = <RequestOptions>[];
  TestAdapter(this.respond);
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? stream,
    Future<void>? cancelFuture,
  ) {
    requests.add(options);
    return respond(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody jsonResponse(Object data, [int status = 200]) =>
    ResponseBody.fromString(
      jsonEncode(data),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );

Dio testDio(TestAdapter adapter, {ApiConfig? config}) =>
    Dio(BaseOptions(baseUrl: 'https://api.api-ninjas.com/v1/'))
      ..httpClientAdapter = adapter
      ..interceptors.add(
        AuthInterceptor(config ?? ApiConfig(apiKey: 'test-key')),
      );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Interceptor автоматически добавляет актуальный ключ', () async {
    final config = ApiConfig(apiKey: 'first');
    final adapter = TestAdapter((_) async => jsonResponse([]));
    final dio = testDio(adapter, config: config);
    await dio.get('geocoding');
    config.apiKey = 'second';
    await dio.get('weather');
    expect(adapter.requests.map((r) => r.headers['X-Api-Key']), [
      'first',
      'second',
    ]);
  });

  test('Без ключа запрос не отправляется', () async {
    final adapter = TestAdapter((_) async => jsonResponse([]));
    final dio = testDio(adapter, config: ApiConfig(apiKey: ''));
    await expectLater(dio.get('weather'), throwsA(isA<DioException>()));
    expect(adapter.requests, isEmpty);
  });

  test('Поиск передаёт город, погода запрашивается по координатам', () async {
    final adapter = TestAdapter(
      (options) async => jsonResponse(
        options.path == 'geocoding' ? [city.toJson()] : weatherJson,
      ),
    );
    final api = WeatherService(testDio(adapter));
    final cities = await api.searchCities('Москва');
    final weather = await api.fetchWeather(cities.single);
    expect(adapter.requests.first.uri.queryParameters['city'], 'Москва');
    expect(adapter.requests.last.queryParameters, {'lat': 55.75, 'lon': 37.62});
    expect(adapter.requests.last.uri.path, '/v1/weather');
    expect(weather.temperature, -3);
    expect(weather.description, 'Снег');
  });

  test('Ошибка ключа превращается в понятное сообщение', () async {
    final api = WeatherService(
      testDio(
        TestAdapter(
          (_) async => jsonResponse({'error': 'Invalid API Key.'}, 403),
        ),
      ),
    );
    final cubit = WeatherCubit(api, CityStorage(MemoryPreferences()));
    addTearDown(cubit.close);
    await cubit.search('Москва');
    expect(cubit.state.loading, isFalse);
    expect(cubit.state.error, contains('API-ключ'));
  });

  test('Пустой результат и повтор поиска', () async {
    var attempt = 0;
    final api = WeatherService(
      testDio(
        TestAdapter(
          (_) async => jsonResponse(++attempt == 1 ? [] : [city.toJson()]),
        ),
      ),
    );
    final cubit = WeatherCubit(api, CityStorage(MemoryPreferences()));
    addTearDown(cubit.close);
    await cubit.search('Москва');
    expect(cubit.state.error, contains('не найден'));
    await cubit.retry();
    expect(cubit.state.results.single.id, city.id);
    expect(cubit.state.error, isNull);
  });

  test('Избранное и история восстанавливаются без дублей', () async {
    final storage = CityStorage(MemoryPreferences());
    final api = WeatherService(
      testDio(TestAdapter((_) async => jsonResponse(weatherJson))),
    );
    final cubit = WeatherCubit(api, storage);
    await cubit.toggleFavorite(city);
    await cubit.loadWeather(city);
    await cubit.loadWeather(city);
    expect(cubit.state.history, hasLength(1));
    await cubit.close();
    final restored = WeatherCubit(api, storage);
    addTearDown(restored.close);
    await restored.restore();
    expect(restored.state.favorites.single.id, city.id);
    expect(restored.state.history.single.name, 'Москва');
    await restored.toggleFavorite(city);
    await restored.clearHistory();
    expect(await storage.load('favorites'), isEmpty);
    expect(await storage.load('history'), isEmpty);
  });

  test('Поздний ответ старого поиска не перезаписывает новый', () async {
    final slow = Completer<ResponseBody>();
    final adapter = TestAdapter(
      (r) => r.queryParameters['city'] == 'старый'
          ? slow.future
          : Future.value(jsonResponse([city.toJson()])),
    );
    final cubit = WeatherCubit(
      WeatherService(testDio(adapter)),
      CityStorage(MemoryPreferences()),
    );
    addTearDown(cubit.close);
    final oldSearch = cubit.search('старый');
    await Future<void>.delayed(Duration.zero);
    await cubit.search('Москва');
    slow.complete(jsonResponse([]));
    await oldSearch;
    expect(cubit.state.query, 'Москва');
    expect(cubit.state.results.single.name, 'Москва');
    expect(cubit.state.error, isNull);
  });

  Future<WeatherCubit> openApp(
    WidgetTester tester, {
    String key = 'test-key',
  }) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await services.reset();
    setupDependencies();
    services<ApiConfig>().apiKey = key;
    services<Dio>().httpClientAdapter = TestAdapter(
      (r) async =>
          jsonResponse(r.path == 'geocoding' ? [city.toJson()] : weatherJson),
    );
    await services.unregister<CityStorage>();
    services.registerSingleton<CityStorage>(CityStorage(MemoryPreferences()));
    final cubit = services<WeatherCubit>();
    addTearDown(() async {
      await cubit.close();
      await services.reset();
    });
    await tester.pumpWidget(
      BlocProvider.value(value: cubit, child: const WeatherApp()),
    );
    return cubit;
  }

  testWidgets('Поиск, просмотр, избранное и обновление на экране телефона', (
    tester,
  ) async {
    final cubit = await openApp(tester);
    await tester.enterText(find.byType(TextField), 'Москва');
    await tester.tap(find.byTooltip('Найти город'));
    await tester.pumpAndSettle();
    expect(find.text('Выберите город'), findsOneWidget);
    await tester.tap(find.widgetWithText(ListTile, 'Москва'));
    await tester.pumpAndSettle();
    expect(find.text('-3°'), findsOneWidget);
    expect(find.text('Снег'), findsOneWidget);
    await tester.tap(find.byTooltip('В избранное').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Мои города'));
    await tester.pumpAndSettle();
    expect(find.text('Москва'), findsOneWidget);
    await tester.tap(find.widgetWithText(ListTile, 'Москва'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, 400));
    await tester.pumpAndSettle();
    expect(cubit.state.weather?.temperature, -3);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Без настроенного ключа отображается понятная ошибка', (
    tester,
  ) async {
    await openApp(tester, key: '');
    expect(find.byTooltip('API-ключ'), findsNothing);
    await tester.enterText(find.byType(TextField), 'Москва');
    await tester.tap(find.byTooltip('Найти город'));
    await tester.pumpAndSettle();
    expect(find.textContaining('lib/api_key.dart'), findsOneWidget);
    final adapter = services<Dio>().httpClientAdapter as TestAdapter;
    expect(adapter.requests, isEmpty);
    expect(tester.takeException(), isNull);
  });
}
