class City {
  final String name;
  final String country;
  final String region;
  final double latitude;
  final double longitude;

  const City({
    required this.name,
    required this.country,
    this.region = '',
    required this.latitude,
    required this.longitude,
  });

  String get id => '$latitude,$longitude';
  String get subtitle =>
      [region, country].where((s) => s.isNotEmpty).join(', ');

  factory City.fromJson(Map<String, dynamic> json) => City(
    name: json['name'] as String,
    country: json['country'] as String? ?? '',
    region: json['state'] as String? ?? '',
    latitude: (json['latitude'] as num).toDouble(),
    longitude: (json['longitude'] as num).toDouble(),
  );

  Map<String, dynamic> toJson() => {
    'name': name,
    'country': country,
    'state': region,
    'latitude': latitude,
    'longitude': longitude,
  };
}

class Weather {
  final double temperature;
  final double feelsLike;
  final int humidity;
  final double windSpeed;
  final int cloudPercent;
  final String condition;
  final DateTime updatedAt;

  Weather.fromJson(Map<String, dynamic> json)
    : temperature = (json['temp'] as num).toDouble(),
      feelsLike = (json['feels_like'] as num).toDouble(),
      humidity = (json['humidity'] as num).toInt(),
      windSpeed = (json['wind_speed'] as num).toDouble(),
      cloudPercent = (json['cloud_pct'] as num).toInt(),
      condition = json['weather'] as String? ?? '',
      updatedAt = DateTime.now();

  String get description => switch (condition) {
    'Clear' => 'Ясно',
    'Clouds' => 'Облачно',
    'Rain' => 'Дождь',
    'Drizzle' => 'Морось',
    'Snow' => 'Снег',
    'Thunderstorm' => 'Гроза',
    'Mist' || 'Fog' || 'Haze' => 'Туман',
    _ => 'Облачность $cloudPercent%',
  };
}
