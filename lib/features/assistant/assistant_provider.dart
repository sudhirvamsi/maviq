import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/l10n/l10n.dart';
import '../../shared/services/place_source.dart';
import 'assistant_texts.dart';
import 'models/assistant_state.dart';
import 'models/message_model.dart';
import 'services/hospital_service.dart';
import 'services/regions.dart';
import 'services/symptom_guide.dart';

/// The conversation. It lives in memory only, and is gone when the app closes.
class AssistantProvider extends ChangeNotifier {
  AssistantProvider(this._prefs, this._places, this._hospitals);

  final SharedPreferences _prefs;
  final PlaceSource _places;
  final HospitalService _hospitals;

  static const _locationKey = 'assistant_location_ok', _languageKey = 'assistant_language', _byHandKey = 'assistant_language_by_hand', _stateKey = 'assistant_state_ok';

  /// Null until the user or the state has settled it.
  ReplyLanguage? get chosenLanguage => ReplyLanguage.choices.where((l) => l.name == _prefs.getString(_languageKey)).firstOrNull;

  /// Of the phone, until one is chosen.
  ReplyLanguage get language => chosenLanguage ?? _phoneLanguage;

  static ReplyLanguage get _phoneLanguage => switch (PlatformDispatcher.instance.locale.languageCode) {
    'hi' => ReplyLanguage.hindi,
    'te' => ReplyLanguage.telugu,
    'ta' => ReplyLanguage.tamil,
    'kn' => ReplyLanguage.kannada,
    'ml' => ReplyLanguage.malayalam,
    'mr' => ReplyLanguage.marathi,
    'bn' => ReplyLanguage.bengali,
    'gu' => ReplyLanguage.gujarati,
    'pa' => ReplyLanguage.punjabi,
    'or' => ReplyLanguage.odia,
    'as' => ReplyLanguage.assamese,
    'ur' => ReplyLanguage.urdu,
    _ => ReplyLanguage.english,
  };

  /// A choice by hand is kept wherever the user goes.
  bool get languageByHand => _prefs.getBool(_byHandKey) ?? false;

  Future<void> chooseLanguage(ReplyLanguage l) => _keepLanguage(l, byHand: true);

  Future<void> _keepLanguage(ReplyLanguage l, {required bool byHand}) async {
    final changed = byHand || l != language;
    await _prefs.setString(_languageKey, l.name);
    await _prefs.setBool(_byHandKey, byHand);
    // What is already on the screen changes too, and so does an answer on its way.
    if (changed) {
      _texts = AssistantTexts(l);
      for (final (i, m) in _messages.indexed) {
        _messages[i] = m.inLanguage(l);
      }
    }
    notifyListeners();
  }

  /// Takes the language of the state the user is in. Asks for the location if
  /// needed. False when the state could not be found.
  Future<bool> followState() async {
    try {
      if (!await _places.hasPermission() && !await _places.requestPermission()) return false;
      await _prefs.setBool(_stateKey, true);
      final here = await _places.here();
      return here != null && await _languageAt(here);
    } catch (e) {
      debugPrint('Language of the state: $e');
      return false;
    }
  }

  Future<bool> _languageAt(Spot here) async {
    final l = Regions.ofState(await _places.stateOf(here)) ?? Regions.nearest(here);
    if (l == null) return false;
    await _keepLanguage(l, byHand: false);
    return true;
  }

  /// In another state since last time? Never asks for anything.
  Future<void> refreshLanguage() async {
    if (languageByHand || _prefs.getBool(_stateKey) != true) return;
    try {
      if (await _places.hasPermission()) await followState();
    } catch (e) {
      debugPrint('Language of the state: $e');
    }
  }

  final _messages = <AssistantMessage>[];
  List<AssistantMessage> get messages => List.unmodifiable(_messages);

  AssistantState _state = AssistantState.idle;
  AssistantState get state => _state;

  HealthNeed? _need;

  /// The last complaint can be an emergency.
  bool get emergency => _need?.emergency ?? false;
  AssistantTexts _texts = const AssistantTexts(ReplyLanguage.english);

  /// Goes up when the conversation is cleared, so that a late answer is dropped.
  int _round = 0;

  void _set(AssistantState s) {
    _state = s;
    notifyListeners();
  }

  void _say(AssistantMessage m) {
    _messages.add(m.fromUser ? m : m.inLanguage(_texts.language));
    notifyListeners();
  }

  Future<void> send(String text) async {
    text = text.trim();
    if (text.isEmpty || _state != AssistantState.idle) return;
    _texts = AssistantTexts(SymptomGuide.languageOf(text, language));
    _say(AssistantMessage.mine(text, language: language));
    final (need, fixed) = SymptomGuide.understand(text, language);
    _need = need;
    if (need == null) {
      List<String> similar(ReplyLanguage l) => SymptomGuide.similar(text, 6, l);
      List<String> examples(ReplyLanguage l) => SymptomGuide.examples('', l);
      return _say(
        similar(language).isEmpty
            ? AssistantMessage((t) => t.help, suggest: examples)
            : AssistantMessage(
                (t) => t.didYouMean,
                suggest: (l) {
                  final found = similar(l);
                  return found.isEmpty ? examples(l) : found;
                },
              ),
      );
    }
    if (fixed != null) _say(AssistantMessage((t) => t.readAs(fixed)));
    if (need.emergency) _say(AssistantMessage((t) => t.emergency, emergency: true));
    final round = _round;
    _set(AssistantState.thinking);
    final allowed = _prefs.getBool(_locationKey) == true && await _places.hasPermission();
    if (round != _round) return;
    if (allowed) return _search();
    _say(AssistantMessage((t) => t.askLocation, action: MessageAction.allowLocation));
    _set(AssistantState.idle);
  }

  Future<void> act(MessageAction action) async {
    if (_need == null || _state != AssistantState.idle) return;
    final round = _round;
    _set(AssistantState.thinking);
    if (action == MessageAction.allowLocation) {
      await _prefs.setBool(_locationKey, true);
      var allowed = false;
      try {
        allowed = await _places.hasPermission() || await _places.requestPermission();
      } catch (e) {
        debugPrint('Location permission: $e');
      }
      if (round != _round) return;
      if (!allowed) {
        _say(AssistantMessage((t) => t.locationRefused, action: MessageAction.allowLocation));
        return _set(AssistantState.idle);
      }
    }
    await _search();
  }

  Future<void> _search() async {
    final round = _round, specialty = _need?.specialty, government = _need?.government ?? false, urgent = emergency;
    AssistantMessage answer;
    try {
      final here = await _places.here();
      if (here == null) {
        answer = AssistantMessage((t) => t.locationOff, action: MessageAction.retry);
      } else {
        // The area name is nice to have; the list does not wait long for it.
        final area = _places.nameOf(here).timeout(const Duration(seconds: 5), onTimeout: () => null);
        final found = await _hospitals.near(here, specialty: specialty, governmentOnly: government, urgent: urgent);
        final name = await area;
        final saved = found.savedAt;
        answer = found.isEmpty
            ? AssistantMessage((t) => government ? t.noGovernment : t.nothingFound, hospitals: found)
            : AssistantMessage(
                (t) => [
                  government ? t.government(name) : t.found(found.specialty, name, matching: found.hasKind),
                  if (urgent && found.emergency.isEmpty) t.noEmergency,
                  if (found.radius > 5000) t.wider,
                  if (saved != null) t.savedOn(const L10n().date(saved)),
                ].join(' '),
                hospitals: found,
              );
      }
    } catch (e) {
      debugPrint('Hospital search: $e');
      answer = AssistantMessage((t) => t.noConnection, action: MessageAction.retry);
    }
    if (round != _round) return;
    _state = AssistantState.idle;
    _say(answer);
  }

  /// A late answer is dropped: the screen was left.
  void leave() {
    _round++;
    _set(AssistantState.idle);
  }

  void clear() {
    _messages.clear();
    _need = null;
    leave();
  }
}
