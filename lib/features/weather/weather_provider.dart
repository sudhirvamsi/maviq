import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../shared/services/place_source.dart';
import 'weather.dart';

enum WeatherProblem { refused, location, connection }

/// The weather where the user is. The location is used only after they agreed.
class WeatherProvider extends ChangeNotifier {
  WeatherProvider(this._prefs, this._places, this._service, {DateTime Function()? now}) : _now = now ?? DateTime.now {
    _restore();
  }

  final SharedPreferences _prefs;
  final PlaceSource _places;
  final WeatherService _service;
  final DateTime Function() _now;

  static const _askedKey = 'weather_asked', _allowedKey = 'weather_location_ok', _savedKey = 'weather_last';
  static const _fresh = Duration(minutes: 30);

  Weather? _weather;
  Spot? _spot;

  /// Null also when the last forecast no longer says anything about now.
  Weather? get weather => _weather == null || _weather!.ahead(_now()).isEmpty ? null : _weather;
  String? get place => _spot?.name;
  DateTime? at;
  WeatherProblem? problem;
  bool busy = false;
  bool get allowed => _prefs.getBool(_allowedKey) ?? false;
  DateTime get now => _now();

  /// Whether the opening screen still has to ask for the location. It does so once.
  Future<bool> shouldAsk() async {
    if (allowed || _prefs.getBool(_askedKey) == true) return false;
    try {
      return !await _places.hasPermission();
    } catch (e) {
      debugPrint('Location permission: $e');
      return false;
    }
  }

  /// Android's own question. Call it only while the reason is on the screen.
  Future<void> askOnce() async {
    await _prefs.setBool(_askedKey, true);
    try {
      if (!await _places.requestPermission(settings: false)) return;
      await _prefs.setBool(_allowedKey, true);
      unawaited(refresh());
    } catch (e) {
      debugPrint('Location permission: $e');
    }
  }

  Future<void> allow() async {
    await _prefs.setBool(_allowedKey, true);
    await refresh(ask: true);
  }

  /// Does nothing before the user agreed, or while the last forecast is fresh.
  /// Asks Android for the permission only when told to.
  Future<void> refresh({bool ask = false, bool force = false}) async {
    if (!allowed || busy) return;
    if (!ask && !force && weather != null && at != null && _now().difference(at!) < _fresh) return;
    busy = true;
    problem = null;
    notifyListeners();
    try {
      problem = await _load(ask);
    } catch (e) {
      debugPrint('Weather: $e');
      problem = WeatherProblem.connection;
    }
    busy = false;
    notifyListeners();
  }

  Future<WeatherProblem?> _load(bool ask) async {
    if (!await _places.hasPermission() && !(ask && await _places.requestPermission())) return WeatherProblem.refused;
    final here = await _places.here();
    if (here == null) return WeatherProblem.location;
    // The weather of another town is worse than none.
    if (_spot != null && metresBetween(_spot!, here) > 30000) _weather = null;
    final name = _places.nameOf(here).timeout(const Duration(seconds: 5), onTimeout: () => null);
    final json = await _service.load(here);
    _weather = Weather.fromJson(json);
    _spot = Spot(here.lat, here.lng, await name);
    at = _now();
    await _prefs.setString(_savedKey, jsonEncode({'at': at!.toIso8601String(), 'lat': here.lat, 'lng': here.lng, 'place': _spot!.name, 'weather': json}));
    return null;
  }

  void _restore() {
    try {
      final text = _prefs.getString(_savedKey);
      if (text == null) return;
      final j = jsonDecode(text) as Map<String, dynamic>;
      _weather = Weather.fromJson(j['weather'] as Map<String, dynamic>);
      _spot = Spot((j['lat'] as num).toDouble(), (j['lng'] as num).toDouble(), j['place'] as String?);
      at = DateTime.parse(j['at'] as String);
    } catch (e) {
      debugPrint('Saved weather not readable: $e');
      _weather = null;
    }
  }
}
