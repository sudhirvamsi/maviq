import 'dart:convert';
import 'dart:math' as math;

import 'package:http/http.dart' as http;

import '../../shared/services/place_source.dart';

enum Sky {
  clear,
  cloudy,
  fog,
  rain,
  storm,
  snow;

  /// From the weather codes of the WMO.
  static Sky of(int code) => switch (code) {
    0 || 1 => clear,
    45 || 48 => fog,
    >= 71 && <= 77 || 85 || 86 => snow,
    >= 51 && <= 82 => rain,
    >= 95 => storm,
    _ => cloudy,
  };
}

/// What older people and children need care for, the most urgent first.
enum Care { storm, heat, cold, rain, fog, good }

class WeatherHour {
  const WeatherHour(this.at, this.temperature, this.feels, this.sky, this.rainChance);
  final DateTime at;
  final double temperature, feels;
  final Sky sky;
  final int rainChance;
}

class WeatherDay {
  const WeatherDay(this.date, this.sky, this.high, this.low, this.rainChance);
  final DateTime date;
  final Sky sky;
  final double high, low;
  final int rainChance;
}

class Weather {
  const Weather({required this.temperature, required this.feels, required this.humidity, required this.wind, required this.sky, required this.night, required this.hours, required this.days});

  final double temperature, feels, wind;
  final int humidity;
  final Sky sky;
  final bool night;
  final List<WeatherHour> hours;
  final List<WeatherDay> days;

  /// It feels this hot or cold, in °C, before there is advice about it.
  static const hot = 38.0, cold = 12.0;

  /// The next twelve hours. Empty once the forecast is too old.
  List<WeatherHour> ahead(DateTime now) => hours.where((h) => h.at.isAfter(now.subtract(const Duration(hours: 1)))).take(12).toList();

  int rainChance(DateTime now) => ahead(now).fold(0, (most, h) => math.max(most, h.rainChance));

  List<Care> cares(DateTime now) {
    final next = ahead(now);
    bool sees(Sky s) => sky == s || next.any((h) => h.sky == s);
    final storm = sees(Sky.storm);
    final found = [
      if (storm) Care.storm,
      if (feels >= hot || next.any((h) => h.feels >= hot)) Care.heat,
      if (feels <= cold || next.any((h) => h.feels <= cold) || sees(Sky.snow)) Care.cold,
      if (!storm && (sky == Sky.rain || next.any((h) => h.sky == Sky.rain && h.rainChance >= 40 || h.rainChance >= 60))) Care.rain,
      if (sees(Sky.fog)) Care.fog,
    ];
    return found.isEmpty ? const [Care.good] : found;
  }

  static Weather fromJson(Map<String, dynamic> j) {
    final now = j['current'] as Map, h = j['hourly'] as Map, d = j['daily'] as Map;
    double number(Object? v) => (v as num).toDouble();
    // A chance of rain is missing for some places.
    int whole(Object? v) => (v as num?)?.round() ?? 0;
    return Weather(
      temperature: number(now['temperature_2m']),
      feels: number(now['apparent_temperature']),
      humidity: whole(now['relative_humidity_2m']),
      wind: number(now['wind_speed_10m']),
      sky: Sky.of(whole(now['weather_code'])),
      night: now['is_day'] == 0,
      hours: [
        for (final (i, t) in (h['time'] as List).indexed)
          WeatherHour(DateTime.parse(t as String), number((h['temperature_2m'] as List)[i]), number((h['apparent_temperature'] as List)[i]), Sky.of(whole((h['weather_code'] as List)[i])), whole((h['precipitation_probability'] as List)[i])),
      ],
      days: [
        for (final (i, t) in (d['time'] as List).indexed)
          WeatherDay(
            DateTime.parse(t as String),
            Sky.of(whole((d['weather_code'] as List)[i])),
            number((d['temperature_2m_max'] as List)[i]),
            number((d['temperature_2m_min'] as List)[i]),
            whole((d['precipitation_probability_max'] as List)[i]),
          ),
      ],
    );
  }
}

/// The forecast of Open-Meteo: free, and without a key. Only the rounded location
/// is sent.
class WeatherService {
  WeatherService({http.Client? client}) : _client = client ?? http.Client();
  final http.Client _client;

  Future<Map<String, dynamic>> load(Spot at) async {
    final url = Uri.https('api.open-meteo.com', '/v1/forecast', {
      // About one kilometre exact, which is enough for the weather.
      'latitude': at.lat.toStringAsFixed(2),
      'longitude': at.lng.toStringAsFixed(2),
      'current': 'temperature_2m,relative_humidity_2m,apparent_temperature,is_day,weather_code,wind_speed_10m',
      'hourly': 'temperature_2m,apparent_temperature,weather_code,precipitation_probability',
      'daily': 'weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max',
      'timezone': 'auto',
      'forecast_days': '7',
      'forecast_hours': '24',
    });
    final r = await _client.get(url, headers: const {'User-Agent': 'com.maviq.app'}).timeout(const Duration(seconds: 20));
    if (r.statusCode != 200) throw http.ClientException('Status ${r.statusCode}', url);
    return jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
  }
}
