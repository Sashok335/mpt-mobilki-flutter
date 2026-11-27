import 'package:flutter_bloc/flutter_bloc.dart';

import '../city_storage.dart';
import '../models.dart';
import '../network/weather_service.dart';
import 'weather_state.dart';

class WeatherCubit extends Cubit<WeatherState> {
  final WeatherService api;
  final CityStorage storage;
  int _request = 0;
  Future<void> _writes = Future.value();
  WeatherCubit(this.api, this.storage) : super(const WeatherState());

  Future<void> restore() async {
    try {
      final favorites = await storage.load('favorites');
      final history = await storage.load('history');
      if (!isClosed) {
        emit(state.copyWith(favorites: favorites, history: history));
      }
    } catch (_) {
      if (!isClosed) {
        emit(state.copyWith(error: 'Не удалось загрузить сохранённые города.'));
      }
    }
  }

  Future<void> search(String query) async {
    query = query.trim();
    if (query.isEmpty) return;
    final request = ++_request;
    emit(
      state.copyWith(
        query: query,
        loading: true,
        results: [],
        clearError: true,
        clearSelection: true,
        clearWeather: true,
      ),
    );
    try {
      final results = await api.searchCities(query);
      if (isClosed || request != _request) return;
      emit(
        state.copyWith(
          results: results,
          loading: false,
          error: results.isEmpty
              ? 'Город не найден. Попробуйте другое название.'
              : null,
        ),
      );
    } catch (error) {
      if (!isClosed && request == _request) {
        emit(state.copyWith(loading: false, error: networkError(error)));
      }
    }
  }

  Future<void> loadWeather(City city) async {
    final request = ++_request;
    emit(
      state.copyWith(
        selectedCity: city,
        loading: true,
        clearWeather: true,
        clearError: true,
      ),
    );
    try {
      final weather = await api.fetchWeather(city);
      if (isClosed || request != _request) return;
      final history = [
        city,
        ...state.history.where((item) => item.id != city.id),
      ].take(8).toList();
      emit(state.copyWith(weather: weather, history: history, loading: false));
      await _save('history', history);
    } catch (error) {
      if (!isClosed && request == _request) {
        emit(state.copyWith(loading: false, error: networkError(error)));
      }
    }
  }

  bool isFavorite(City city) =>
      state.favorites.any((item) => item.id == city.id);

  Future<void> toggleFavorite(City city) async {
    final favorites = isFavorite(city)
        ? state.favorites.where((item) => item.id != city.id).toList()
        : [city, ...state.favorites];
    emit(state.copyWith(favorites: favorites));
    await _save('favorites', favorites);
  }

  Future<void> clearHistory() async {
    emit(state.copyWith(history: []));
    await _save('history', []);
  }

  Future<void> retry() async {
    if (state.selectedCity != null) {
      await loadWeather(state.selectedCity!);
    } else if (state.query.isNotEmpty) {
      await search(state.query);
    }
  }

  Future<void> _save(String key, List<City> cities) {
    // Записываем изменения по порядку при нескольких быстрых нажатиях.
    _writes = _writes.then((_) => storage.save(key, cities)).catchError((
      Object _,
    ) {
      if (!isClosed) {
        emit(
          state.copyWith(error: 'Не удалось сохранить города на устройстве.'),
        );
      }
    });
    return _writes;
  }
}
