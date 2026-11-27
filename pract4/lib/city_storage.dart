import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

class CityStorage {
  final SharedPreferencesAsync preferences;
  CityStorage(this.preferences);

  Future<List<City>> load(String key) async {
    final items = await preferences.getStringList(key) ?? [];
    return items
        .map((item) => City.fromJson(jsonDecode(item) as Map<String, dynamic>))
        .toList();
  }

  Future<void> save(String key, List<City> cities) => preferences.setStringList(
    key,
    cities.map((city) => jsonEncode(city.toJson())).toList(),
  );
}
