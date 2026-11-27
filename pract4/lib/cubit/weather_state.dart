import '../models.dart';

class WeatherState {
  final List<City> results;
  final List<City> favorites;
  final List<City> history;
  final City? selectedCity;
  final Weather? weather;
  final bool loading;
  final String? error;
  final String query;

  const WeatherState({
    this.results = const [],
    this.favorites = const [],
    this.history = const [],
    this.selectedCity,
    this.weather,
    this.loading = false,
    this.error,
    this.query = '',
  });

  WeatherState copyWith({
    List<City>? results,
    List<City>? favorites,
    List<City>? history,
    City? selectedCity,
    Weather? weather,
    bool? loading,
    String? error,
    String? query,
    bool clearSelection = false,
    bool clearWeather = false,
    bool clearError = false,
  }) => WeatherState(
    results: results ?? this.results,
    favorites: favorites ?? this.favorites,
    history: history ?? this.history,
    selectedCity: clearSelection ? null : selectedCity ?? this.selectedCity,
    weather: clearWeather ? null : weather ?? this.weather,
    loading: loading ?? this.loading,
    error: clearError ? null : error ?? this.error,
    query: query ?? this.query,
  );
}
