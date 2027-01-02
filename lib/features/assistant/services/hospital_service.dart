import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../../shared/services/place_source.dart';
import 'symptom_guide.dart';

class Hospital {
  const Hospital({required this.name, required this.spot, this.phone, this.address, this.about = '', this.government = false, this.emergency = false, this.full = true, this.metres = 0});
  final String name;
  final Spot spot;
  final String? phone, address;

  /// Name and speciality tags, to tell what it treats.
  final String about;

  /// Run by the state, as its tags or its name say.
  final bool government;

  /// Takes emergencies, as its tags or its name say. Most say nothing.
  final bool emergency;

  /// A hospital, not a clinic or a dentist.
  final bool full;

  static final _emergency = RegExp(r'\b(emergency|trauma|casualty|accident)\b|ఎమర్జెన్సీ|अपघात|आपातकाल|ट्रॉमा', caseSensitive: false);

  /// Of no use after an accident, even when open day and night.
  static const _narrow = {Specialty.eye, Specialty.dental, Specialty.skin, Specialty.ent, Specialty.women, Specialty.children};

  /// Whether to send someone there in an emergency that needs [wanted].
  bool helpsInEmergency(Specialty? wanted) => specialties.isEmpty || specialties.contains(wanted) || !_narrow.containsAll(specialties);

  static final _government = RegExp(
    r'\bgov(t|ernment|erment)?\b|sarkar|rajkiya|\b(zill?a|jill?a|sadar|sub.?district|sub.?divisional|taluka?|tehsil|referral|rural) hospital|mohalla clinic|namma clinic|arogya mandir|wellness cent|\b(district|area|civil|municipal) hospital|\b(primary|community|urban|rural) health cent|\burban primary health|\b(u?phc|chc|esic?)\b|basti da|ప్రభుత్వ|सरकारी|राजकीय|शासकीय|जिला अस्पताल|அரசு|ಸರ್ಕಾರಿ|ಜಿಲ್ಲಾ|സർക്കാർ|താലൂക്ക്|সরকারি|সদর|જનરલ હોસ્પિટલ|સરકારી|ਸਰਕਾਰੀ|ସରକାରୀ|চৰকাৰী',
    caseSensitive: false,
  );
  static final _stateOperator = RegExp(r'\bgov|municipal|ministry|vaidya vidhana|ప్రభుత్వ', caseSensitive: false);
  static final _centre = RegExp(r'health cent|wellness cent|arogya mandir|mohalla clinic|namma clinic|\b(u?phc|chc)\b|basti da|dispens', caseSensitive: false);

  /// Mostly first aid and common illness, not a full hospital.
  bool get isHealthCentre => _centre.hasMatch(about);

  /// Straight line from the user, not along the road.
  final double metres;

  Set<Specialty> get specialties => Specialty.ofPlace(about);

  Hospital from(Spot here) => Hospital(name: name, spot: spot, phone: phone, address: address, about: about, government: government, emergency: emergency, full: full, metres: metresBetween(here, spot));

  Map<String, Object?> toJson() => {'name': name, 'lat': spot.lat, 'lng': spot.lng, 'phone': phone, 'address': address, 'about': about, 'government': government, 'emergency': emergency, 'full': full};

  static Hospital fromJson(Map<String, dynamic> j) => Hospital(
    name: j['name'] as String,
    spot: Spot((j['lat'] as num).toDouble(), (j['lng'] as num).toDouble()),
    phone: j['phone'] as String?,
    address: j['address'] as String?,
    about: j['about'] as String? ?? '',
    government: j['government'] as bool? ?? false,
    emergency: j['emergency'] as bool? ?? false,
    full: j['full'] as bool? ?? true,
  );

  /// One entry of OpenStreetMap, or null when it has no name or place.
  static Hospital? fromOsm(Map<String, dynamic> e) {
    final tags = (e['tags'] as Map?)?.cast<String, dynamic>() ?? const {};
    final at = (e['center'] as Map?) ?? e;
    final name = tags['name'] as String?, lat = at['lat'] as num?, lng = at['lon'] as num?;
    if (name == null || lat == null || lng == null) return null;
    String? first(List<String> keys) => keys.map((k) => tags[k] as String?).where((v) => v != null && v.trim().isNotEmpty).firstOrNull?.trim();
    // Several numbers can share one tag.
    final phone = first(const ['phone', 'contact:phone', 'contact:mobile'])?.split(RegExp('[;,/]')).first.trim();
    final names = [name, tags['name:en'], tags['official_name']].whereType<String>().join(' ; ');
    final government = switch (tags['operator:type']) {
      'government' || 'public' => true,
      'private' || 'religious' || 'ngo' => false,
      _ => _government.hasMatch(names) || _stateOperator.hasMatch('${tags['operator'] ?? ''}'),
    };
    final about = [names, tags['healthcare:speciality'], if (tags['amenity'] == 'dentist') 'dental'].whereType<String>().join(' ; ');
    return Hospital(
      name: name,
      spot: Spot(lat.toDouble(), lng.toDouble()),
      phone: phone == null || phone.isEmpty ? null : phone,
      address: first(const ['addr:full']) ?? [tags['addr:street'], tags['addr:suburb'], tags['addr:city']].whereType<String>().join(', ').nullIfEmpty,
      government: government,
      emergency: switch (tags['emergency']) {
        'yes' => true,
        'no' => false,
        _ => _emergency.hasMatch(about),
      },
      full: tags['amenity'] == 'hospital' || tags['healthcare'] == 'hospital',
      about: about,
    );
  }
}

extension on String {
  String? get nullIfEmpty => isEmpty ? null : this;
}

class HospitalResult {
  const HospitalResult({required this.here, required this.matching, required this.others, this.emergency = const [], this.urgent = false, this.government = const [], this.all = const [], this.radius = 5000, this.specialty, this.savedAt});
  final Spot here;
  final Specialty? specialty;

  /// Known to take emergencies. Filled, and shown first, only when [urgent].
  final List<Hospital> emergency;

  /// Searched for an emergency.
  final bool urgent;

  /// Shown first, whatever the map says they treat: a general hospital seldom lists it.
  final List<Hospital> government;

  /// Their name or tags say that they treat this.
  final List<Hospital> matching;

  /// Nearby, but the map does not say what they treat.
  final List<Hospital> others;

  /// Every one within [radius] metres, nearest first.
  final List<Hospital> all;
  final int radius;

  /// Set when the list is an earlier one because there was no connection.
  final DateTime? savedAt;

  bool get isEmpty => emergency.isEmpty && government.isEmpty && matching.isEmpty && others.isEmpty;

  /// At least one is known to treat this.
  bool get hasKind => matching.isNotEmpty || [...emergency, ...government].any((h) => h.specialties.contains(specialty));
}

/// Hospitals around a place, from OpenStreetMap: free, and without a key. Only the
/// rounded location is sent. What the user complains of stays on the phone.
class HospitalService {
  HospitalService(this._prefs, {http.Client? client, DateTime Function()? now}) : _client = client ?? http.Client(), _now = now ?? DateTime.now;

  final SharedPreferences _prefs;
  final http.Client _client;
  final DateTime Function() _now;

  static final _server = Uri.https('overpass-api.de', '/api/interpreter');
  static const _key = 'hospitals_nearby_3';
  static const _radii = [5000, 20000];

  /// Searched beyond the radius, so that the list stays whole after a few steps.
  static const _margin = 500;
  static const _fresh = Duration(hours: 24);

  /// Everything within 5 km, or within 20 km when there is nothing so close.
  /// Throws when nothing could be loaded and no earlier list fits this place.
  Future<HospitalResult> near(Spot here, {Specialty? specialty, bool governmentOnly = false, bool urgent = false}) async {
    final saved = _saved(here);
    late HospitalResult result;
    for (final radius in _radii) {
      final covers = saved != null && saved.radius >= radius;
      DateTime? savedAt;
      List<Hospital> list;
      if (covers && saved.metres <= _margin && _now().difference(saved.at) < _fresh) {
        list = saved.list;
      } else {
        try {
          list = await _load(here, radius);
          await _save(here, radius, list);
        } catch (e) {
          debugPrint('Hospitals not loaded: $e');
          if (!covers) rethrow;
          list = saved.list;
          savedAt = saved.at;
        }
      }
      result = pick(list, here, specialty, radius: radius, governmentOnly: governmentOnly, urgent: urgent, savedAt: savedAt);
      if (!result.isEmpty) break;
    }
    return result;
  }

  /// Nearest first. Hospitals that are plainly for something else are only in
  /// [HospitalResult.all].
  static HospitalResult pick(List<Hospital> found, Spot here, Specialty? specialty, {int radius = 5000, bool governmentOnly = false, bool urgent = false, DateTime? savedAt}) {
    final sorted = [for (final h in found) h.from(here)].where((h) => h.metres <= radius).toList()..sort((a, b) => a.metres.compareTo(b.metres));
    final wanted = specialty == Specialty.general ? null : specialty;
    final state = sorted.where((h) => h.government && (wanted == null || h.specialties.isEmpty || h.specialties.contains(wanted))).toList();
    final emergency = [
      if (urgent)
        for (final h in sorted)
          if (h.emergency && (h.government || !governmentOnly) && h.helpsInEmergency(wanted)) h,
    ].take(5).toList();
    state.removeWhere(emergency.contains);
    if (governmentOnly) return HospitalResult(here: here, specialty: wanted, emergency: emergency, urgent: urgent, government: state.take(8).toList(), matching: const [], others: const [], all: sorted, radius: radius, savedAt: savedAt);
    // Health centres are many and close, and must not hide the hospital.
    final full = state.where((h) => !h.isHealthCentre).take(2), centres = state.where((h) => h.isHealthCentre);
    final government = [...full, ...centres.take(!urgent && (wanted == null || full.isEmpty) ? 1 : 0)]..sort((a, b) => a.metres.compareTo(b.metres));
    // A clinic is no help in an emergency.
    final rest = sorted.where((h) => !government.contains(h) && !emergency.contains(h) && (!urgent || (h.full && !h.isHealthCentre)));
    final matching = wanted == null ? <Hospital>[] : rest.where((h) => h.specialties.contains(wanted)).take(5).toList();
    final others = rest.where((h) => h.specialties.isEmpty).take(wanted == null ? 6 : (matching.length >= 3 ? 2 : 4)).toList();
    // Better an eye hospital, named as one, than to say that there is none.
    // In an emergency a full hospital further away comes before that.
    if (emergency.isEmpty && government.isEmpty && matching.isEmpty && others.isEmpty && (!urgent || radius == _radii.last)) others.addAll(sorted.take(4));
    return HospitalResult(here: here, specialty: wanted, all: sorted, radius: radius, emergency: emergency, urgent: urgent, government: government, matching: matching, others: others, savedAt: savedAt);
  }

  Future<List<Hospital>> _load(Spot here, int radius) async {
    // About 100 metres exact, which is enough to search with.
    final at = '${here.lat.toStringAsFixed(3)},${here.lng.toStringAsFixed(3)}';
    final reach = radius + _margin;
    final query =
        '[out:json][timeout:20];(nwr["amenity"~"^(hospital|clinic|dentist)\$"]["name"](around:$reach,$at);nwr["healthcare"~"^(hospital|centre|clinic)\$"]["name"](around:$reach,$at););out center tags 3000;';
    final r = await _client.post(_server, headers: const {'User-Agent': 'com.maviq.app'}, body: {'data': query}).timeout(const Duration(seconds: 25));
    if (r.statusCode != 200) throw http.ClientException('Status ${r.statusCode}', _server);
    final data = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
    final elements = data['elements'] as List;
    // The server reports running out of time in a remark, with an empty list.
    if (elements.isEmpty && data['remark'] != null) throw http.ClientException('${data['remark']}', _server);
    return [for (final e in elements) ?Hospital.fromOsm((e as Map).cast<String, dynamic>())];
  }

  Future<void> _save(Spot here, int radius, List<Hospital> list) {
    return _prefs.setString(_key, jsonEncode({'lat': here.lat, 'lng': here.lng, 'radius': radius, 'at': _now().toIso8601String(), 'list': list}));
  }

  /// The last list, if it was made within 2 km of here.
  ({List<Hospital> list, int radius, double metres, DateTime at})? _saved(Spot here) {
    try {
      final text = _prefs.getString(_key);
      if (text == null) return null;
      final j = jsonDecode(text) as Map<String, dynamic>;
      final metres = metresBetween(here, Spot((j['lat'] as num).toDouble(), (j['lng'] as num).toDouble()));
      if (metres > 2000) return null;
      return (list: [for (final h in j['list'] as List) Hospital.fromJson((h as Map).cast<String, dynamic>())], radius: j['radius'] as int, metres: metres, at: DateTime.parse(j['at'] as String));
    } catch (e) {
      debugPrint('Saved hospitals not readable: $e');
      return null;
    }
  }
}
