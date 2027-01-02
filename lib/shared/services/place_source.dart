import 'package:flutter/widgets.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

import '../../core/l10n/l10n.dart';

/// Where a walk started or ended, with a readable name once one is known.
class Spot {
  const Spot(this.lat, this.lng, [this.name]);
  final double lat, lng;
  final String? name;
}

/// One reading while walking. [accuracy] is in metres.
class TrackPoint {
  const TrackPoint(this.spot, this.at, this.accuracy);
  final Spot spot;
  final DateTime at;
  final double accuracy;
}

double metresBetween(Spot a, Spot b) => Geolocator.distanceBetween(a.lat, a.lng, b.lat, b.lng);

/// Phone location and place names. Used only for walks started with the button,
/// and for the hospital search and the weather once the user has agreed to them.
/// Replaceable in tests.
class PlaceSource {
  Future<bool> hasPermission() async => _usable(await Geolocator.checkPermission());

  /// Sends the user to system settings when Android will no longer ask, unless
  /// [settings] is false.
  Future<bool> requestPermission({bool settings = true}) async {
    final p = await Geolocator.requestPermission();
    if (settings && p == LocationPermission.deniedForever) await Geolocator.openAppSettings();
    return _usable(p);
  }

  static bool _usable(LocationPermission p) => p == LocationPermission.whileInUse || p == LocationPermission.always;

  /// Null when location is off, not allowed or cannot be found in time.
  Future<Spot?> here() async {
    try {
      if (!await hasPermission() || !await Geolocator.isLocationServiceEnabled()) return null;
      final p = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 20)),
      );
      return Spot(p.latitude, p.longitude);
    } catch (e) {
      debugPrint('No location: $e');
      return null;
    }
  }

  /// The way as it is walked. Goes on with the screen off; Android shows a
  /// notification for as long as someone listens.
  Stream<TrackPoint> track() => Geolocator.getPositionStream(
    locationSettings: AndroidSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 5,
      intervalDuration: const Duration(seconds: 4),
      foregroundNotificationConfig: ForegroundNotificationConfig(
        notificationTitle: const L10n().t('Walk in progress'),
        notificationText: const L10n().t('Your route is being recorded. Open MAVIQ to pause or end.'),
        notificationChannelName: const L10n().t('Walk in progress'),
        notificationIcon: const AndroidResource(name: 'ic_notification'),
        enableWakeLock: true,
        setOngoing: true,
      ),
    ),
  ).map((p) => TrackPoint(Spot(p.latitude, p.longitude), p.timestamp, p.accuracy));

  /// The state or region, in English. Null like [nameOf].
  Future<String?> stateOf(Spot s) async {
    try {
      final found = await Geocoding(locale: const Locale('en')).placemarkFromCoordinates(s.lat, s.lng).timeout(const Duration(seconds: 8));
      return found.map((p) => p.administrativeArea).where((x) => x != null && x.isNotEmpty).firstOrNull;
    } catch (e) {
      debugPrint('No state: $e');
      return null;
    }
  }

  /// A street or area name. Null without internet or when nothing is known there.
  Future<String?> nameOf(Spot s) async {
    try {
      final found = await Geocoding(locale: const Locale('en')).placemarkFromCoordinates(s.lat, s.lng).timeout(const Duration(seconds: 15));
      if (found.isEmpty) return null;
      final p = found.first;
      final parts = <String>{
        for (final x in [p.thoroughfare, p.subLocality, p.locality])
          if (x != null && x.trim().isNotEmpty) x.trim(),
      };
      if (parts.isNotEmpty) return parts.join(', ');
      return [p.name, p.administrativeArea].where((x) => x != null && x.isNotEmpty).firstOrNull;
    } catch (e) {
      debugPrint('No place name: $e');
      return null;
    }
  }
}
