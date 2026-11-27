import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'cubit/weather_cubit.dart';
import 'cubit/weather_state.dart';
import 'models.dart';

class WeatherPage extends StatefulWidget {
  const WeatherPage({super.key});
  @override
  State<WeatherPage> createState() => _WeatherPageState();
}

class _WeatherPageState extends State<WeatherPage> {
  final _searchController = TextEditingController();
  int _tab = 0;

  void _search() {
    final query = _searchController.text.trim();
    if (query.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Введите название города')));
      return;
    }
    FocusScope.of(context).unfocus();
    context.read<WeatherCubit>().search(query);
  }

  void _openCity(City city) {
    FocusScope.of(context).unfocus();
    setState(() {
      _tab = 0;
      _searchController.text = city.name;
    });
    context.read<WeatherCubit>().loadWeather(city);
  }

  Widget _cityTile(City city) {
    final cubit = context.read<WeatherCubit>();
    return Card(
      child: ListTile(
        leading: const Icon(Icons.location_city),
        title: Text(city.name),
        subtitle: Text(city.subtitle),
        onTap: () => _openCity(city),
        trailing: IconButton(
          tooltip: cubit.isFavorite(city)
              ? 'Убрать из избранного'
              : 'В избранное',
          icon: Icon(
            cubit.isFavorite(city) ? Icons.star : Icons.star_border,
            color: cubit.isFavorite(city) ? Colors.amber.shade800 : null,
          ),
          onPressed: () => cubit.toggleFavorite(city),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Погода по городам')),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (value) => setState(() => _tab = value),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.search), label: 'Поиск'),
          NavigationDestination(
            icon: Icon(Icons.star_outline),
            label: 'Мои города',
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: BlocBuilder<WeatherCubit, WeatherState>(
              builder: (context, state) {
                final cubit = context.read<WeatherCubit>();
                return RefreshIndicator(
                  onRefresh: state.loading ? () async {} : cubit.retry,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    children: [
                      if (_tab == 0) ...[
                        TextField(
                          controller: _searchController,
                          textInputAction: TextInputAction.search,
                          onSubmitted: (_) => _search(),
                          decoration: InputDecoration(
                            labelText: 'Название города',
                            hintText: 'Например, Москва или London',
                            prefixIcon: const Icon(Icons.location_on_outlined),
                            suffixIcon: IconButton(
                              tooltip: 'Найти город',
                              onPressed: _search,
                              icon: const Icon(Icons.search),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                      if (state.loading)
                        const Padding(
                          padding: EdgeInsets.only(bottom: 16),
                          child: LinearProgressIndicator(),
                        ),
                      if (state.error != null)
                        Card(
                          color: Theme.of(context).colorScheme.errorContainer,
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(state.error!),
                                TextButton(
                                  onPressed: state.loading ? null : cubit.retry,
                                  child: const Text('Повторить'),
                                ),
                              ],
                            ),
                          ),
                        ),
                      if (_tab == 0) ...[
                        if (state.selectedCity != null && state.weather != null)
                          _WeatherCard(
                            city: state.selectedCity!,
                            weather: state.weather!,
                            favorite: cubit.isFavorite(state.selectedCity!),
                            onFavorite: () =>
                                cubit.toggleFavorite(state.selectedCity!),
                            onRefresh: () =>
                                cubit.loadWeather(state.selectedCity!),
                          ),
                        if (state.selectedCity == null &&
                            state.results.isNotEmpty) ...[
                          const Text(
                            'Выберите город',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 8),
                          ...state.results.map(_cityTile),
                        ],
                        if (state.query.isEmpty &&
                            state.selectedCity == null &&
                            !state.loading)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 32),
                            child: Column(
                              children: [
                                Icon(
                                  Icons.cloud_outlined,
                                  size: 72,
                                  color: Color(0xFF2874BD),
                                ),
                                SizedBox(height: 12),
                                Text(
                                  'Какая погода в вашем городе?',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(fontSize: 20),
                                ),
                                SizedBox(height: 8),
                                Text(
                                  'Найдите город и добавьте его в избранное.',
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          ),
                        if (state.history.isNotEmpty) ...[
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  'Недавно смотрели',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                              ),
                              TextButton(
                                onPressed: cubit.clearHistory,
                                child: const Text('Очистить'),
                              ),
                            ],
                          ),
                          ...state.history.map(_cityTile),
                        ],
                      ] else ...[
                        Text(
                          'Мои города',
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        const SizedBox(height: 8),
                        if (state.favorites.isEmpty)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 40),
                            child: Text(
                              'Пока нет избранных городов.\nНажмите на звезду рядом с городом.',
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ...state.favorites.map(_cityTile),
                      ],
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _WeatherCard extends StatelessWidget {
  final City city;
  final Weather weather;
  final bool favorite;
  final VoidCallback onFavorite;
  final VoidCallback onRefresh;
  const _WeatherCard({
    required this.city,
    required this.weather,
    required this.favorite,
    required this.onFavorite,
    required this.onRefresh,
  });

  IconData get weatherIcon => switch (weather.condition) {
    'Clear' => Icons.wb_sunny_outlined,
    'Rain' || 'Drizzle' => Icons.water_drop_outlined,
    'Snow' => Icons.ac_unit,
    'Thunderstorm' => Icons.thunderstorm_outlined,
    _ => Icons.cloud_outlined,
  };

  @override
  Widget build(BuildContext context) {
    final time = weather.updatedAt;
    final updated =
        '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    city.name,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                ),
                IconButton(
                  tooltip: favorite ? 'Убрать из избранного' : 'В избранное',
                  onPressed: onFavorite,
                  icon: Icon(
                    favorite ? Icons.star : Icons.star_border,
                    color: favorite ? Colors.amber.shade800 : null,
                  ),
                ),
              ],
            ),
            Text(city.subtitle),
            const SizedBox(height: 16),
            Row(
              children: [
                Icon(
                  weatherIcon,
                  size: 60,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 16),
                Text(
                  '${weather.temperature.round()}°',
                  style: const TextStyle(fontSize: 64),
                ),
              ],
            ),
            Text(
              weather.description,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 20,
              runSpacing: 12,
              children: [
                _metric('Ощущается', '${weather.feelsLike.round()}°C'),
                _metric('Ветер', '${weather.windSpeed.toStringAsFixed(1)} м/с'),
                _metric('Влажность', '${weather.humidity}%'),
                _metric('Облачность', '${weather.cloudPercent}%'),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Обновлено в $updated',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
                IconButton(
                  tooltip: 'Обновить погоду',
                  onPressed: onRefresh,
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _metric(String label, String value) => SizedBox(
    width: 120,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label),
        Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
      ],
    ),
  );
}
