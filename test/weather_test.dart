import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:maviq/app.dart';
import 'package:maviq/features/assistant/services/symptom_guide.dart';
import 'package:maviq/core/widgets/glass.dart';
import 'package:maviq/features/home/home_page.dart';
import 'package:maviq/features/home/tools.dart';
import 'package:maviq/features/weather/sky_scene.dart';
import 'package:maviq/features/weather/weather.dart';
import 'package:maviq/features/weather/weather_badge.dart';
import 'package:maviq/features/weather/weather_provider.dart';
import 'package:maviq/features/weather/weather_texts.dart';
import 'package:maviq/shared/services/place_source.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';

/// An answer of Open-Meteo that begins at [from].
Map<String, Object?> forecast(DateTime from, {int code = 0, int? later, double feels = 27, int chance = 0, bool day = true}) {
  final start = DateTime(from.year, from.month, from.day, from.hour);
  String iso(DateTime d) => d.toIso8601String().substring(0, 16);
  return {
    'current': {'temperature_2m': 26.4, 'relative_humidity_2m': 62, 'apparent_temperature': feels, 'is_day': day ? 1 : 0, 'weather_code': code, 'wind_speed_10m': 8.2},
    'hourly': {
      'time': [for (var i = 0; i < 24; i++) iso(start.add(Duration(hours: i)))],
      'temperature_2m': [for (var i = 0; i < 24; i++) 26.0 - i % 8],
      'apparent_temperature': [for (var i = 0; i < 24; i++) feels],
      'weather_code': [for (var i = 0; i < 24; i++) i >= 14 ? later ?? code : code],
      'precipitation_probability': [for (var i = 0; i < 24; i++) i == 3 ? null : chance],
    },
    'daily': {
      'time': [for (var i = 0; i < 7; i++) iso(DateTime(start.year, start.month, start.day + i)).substring(0, 10)],
      'weather_code': [
        for (var i = 0; i < 7; i++) const [0, 3, 61, 95, 45, 2, 0][i],
      ],
      'temperature_2m_max': [for (var i = 0; i < 7; i++) 29.0 + i % 3],
      'temperature_2m_min': [for (var i = 0; i < 7; i++) 19.0 - i % 3],
      'precipitation_probability_max': [for (var i = 0; i < 7; i++) i * 15],
    },
  };
}

http.Response answer(Map<String, Object?> j) => http.Response.bytes(utf8.encode(jsonEncode(j)), 200);

/// Not allowed until Android has asked.
class _Asked extends FakePlaces {
  _Asked() {
    allowed = false;
  }
  bool answer = true;
  @override
  Future<bool> requestPermission({bool settings = true}) async {
    asked++;
    return allowed = answer;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final now = DateTime(2027, 1, 2, 15, 20);

  group('care', () {
    List<Care> cares({int code = 0, int? later, double feels = 27, int chance = 0}) => Weather.fromJson(forecast(now, code: code, later: later, feels: feels, chance: chance).cast()).cares(now);
    test('follows the weather of the next hours', () {
      expect(cares(), [Care.good]);
      expect(cares(feels: 41), [Care.heat]);
      expect(cares(feels: 8), [Care.cold]);
      expect(cares(code: 61, chance: 80), [Care.rain]);
      expect(cares(chance: 70), [Care.rain]);
      expect(cares(code: 95, chance: 90, feels: 40), [Care.storm, Care.heat]);
      expect(cares(code: 45, feels: 9), [Care.cold, Care.fog]);
      expect(cares(code: 73, feels: -2), [Care.cold]);
      expect(cares(later: 95), [Care.good], reason: 'a storm in 14 hours is not for now');
    });
    test('an old forecast says nothing', () {
      final w = Weather.fromJson(forecast(now).cast());
      expect(w.ahead(now), hasLength(12));
      expect(w.ahead(now.add(const Duration(days: 2))), isEmpty);
    });
  });

  test('every language has every text', () {
    final keys = weatherWords[ReplyLanguage.english]!.keys.toSet();
    expect(
      keys,
      containsAll({
        for (final c in Care.values) ...[c.name, '${c.name}Older', '${c.name}Child'],
        for (final s in Sky.values) s.name,
      }),
    );
    for (final l in ReplyLanguage.choices) {
      final words = weatherWords[l]!;
      expect(words.keys.toSet(), keys, reason: l.name);
      expect(words.values.where((v) => v.trim().isEmpty), isEmpty);
      for (final k in keys) {
        expect('|'.allMatches(words[k]!).length, '|'.allMatches(weatherWords[ReplyLanguage.english]![k]!).length, reason: '${l.name} $k');
      }
      expect(words['note'], contains('108'));
      expect(words['heatOlder'], contains('108'));
    }
  });

  test('nobody is sent out at night', () {
    const t = WeatherTexts(ReplyLanguage.english);
    expect(t.tipsChild(Care.good).first, contains('play outside'));
    expect(t.tipsChild(Care.good, night: true), hasLength(1));
    expect(t.tipsOlder(Care.good, night: true).single, contains('medicines'));
    expect(t.tipsOlder(Care.heat, night: true), hasLength(3));
  });

  group('provider', () {
    late SharedPreferences prefs;
    late DateTime clock;
    late FakePlaces places;
    late List<Uri> asked;
    var online = true;
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      clock = now;
      places = FakePlaces();
      asked = [];
      online = true;
    });
    WeatherProvider create() => WeatherProvider(
      prefs,
      places,
      WeatherService(
        client: MockClient((q) async {
          asked.add(q.url);
          return online ? answer(forecast(clock)) : throw const SocketException('offline');
        }),
      ),
      now: () => clock,
    );

    test('uses no location before the user agreed', () async {
      final p = create();
      await p.refresh();
      expect(asked, isEmpty);
      await p.allow();
      expect(p.weather!.temperature, 26.4);
      expect(p.place, 'Necklace Road, Hyderabad');
      expect(asked.single.queryParameters, containsPair('latitude', '17.42'));
      expect(asked.single.queryParameters, containsPair('longitude', '78.47'));
    });

    test('asks again only after half an hour, and keeps the last one offline', () async {
      await create().allow();
      final p = create();
      expect(p.weather, isNotNull, reason: 'from the last time');
      await p.refresh();
      expect(asked, hasLength(1));
      clock = clock.add(const Duration(hours: 2));
      online = false;
      await p.refresh();
      expect(asked, hasLength(2));
      expect(p.problem, WeatherProblem.connection);
      expect(p.weather, isNotNull);
      clock = clock.add(const Duration(days: 2));
      expect(p.weather, isNull);
    });

    test('the weather of another town is not shown', () async {
      final p = create();
      await p.allow();
      places.at = const Spot(13.08, 80.27);
      online = false;
      await p.refresh(force: true);
      expect(p.weather, isNull);
    });

    test('a refused location says so', () async {
      places.allowed = false;
      final p = create();
      await p.allow();
      expect(p.problem, WeatherProblem.refused);
      expect(asked, isEmpty);
    });
  });

  group('screen', () {
    setUpAll(() async {
      await initializeDateFormatting();
      for (final f in ['LexendExa', 'PlusJakartaSans']) {
        await (FontLoader(f)..addFont(File('assets/fonts/$f.ttf').readAsBytes().then(ByteData.sublistView))).load();
      }
    });

    Future<void> settle(WidgetTester tester) async {
      for (var i = 0; i < 6; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 15)));
        await tester.pump(const Duration(milliseconds: 300));
      }
    }

    Future<TestEnv> open(
      WidgetTester tester,
      Map<String, Object?> Function() sky, {
      Size size = const Size(400, 850),
      double text = 1,
      bool still = true,
      ReplyLanguage language = ReplyLanguage.english,
    }) async {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      tester.platformDispatcher
        ..accessibilityFeaturesTestValue = FakeAccessibilityFeatures(disableAnimations: still)
        ..textScaleFactorTestValue = text;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      final env = (await tester.runAsync(() => createEnv(noIsolate: true, web: MockClient((_) async => answer(sky())))))!;
      addTearDown(env.close);
      await tester.runAsync(() => env.services.assistant.chooseLanguage(language));
      await tester.pumpWidget(MaviqApp(services: env.services, showSplash: false));
      await tester.pump(const Duration(seconds: 1));
      env.services.detailNavigator.currentState!.push(MaterialPageRoute<void>(builder: toolById('weather')!.build));
      await settle(tester);
      return env;
    }

    testWidgets('asks first, then shows the weather and the care, also on Home', (tester) async {
      final env = await open(tester, () => forecast(DateTime.now(), code: 61, chance: 80));
      expect(env.services.weather.weather, isNull);
      await tester.tap(find.text('Use my location'));
      await settle(tester);
      expect(find.text('26°'), findsWidgets);
      expect(find.text('Rain'), findsWidgets);
      expect(find.text('For older people'), findsOneWidget);
      for (final e in find.descendant(of: find.byType(ListView).hitTestable(), matching: find.byType(RichText)).evaluate()) {
        final text = e.widget as RichText;
        if (text.text.toPlainText().contains('°')) expect(text.text.style!.color, Colors.white);
      }
      await tester.ensureVisible(find.text('For children'));
      await settle(tester);
      expect(find.textContaining('mosquito net'), findsOneWidget);
      await tester.runAsync(() => env.services.assistant.chooseLanguage(ReplyLanguage.telugu));
      await settle(tester);
      expect(find.text('పిల్లలకు'), findsOneWidget);
      env.services.detailNavigator.currentState!.pop();
      await settle(tester);
      expect(find.text('26°').hitTestable(), findsOneWidget, reason: 'the corner of Home');
      expect(tester.getTopLeft(find.byType(WeatherBadge)).dx, greaterThan(200));
      expect(tester.getTopLeft(find.byType(WeatherBadge)).dy, lessThan(80));
      Finder glass(Finder f) => find.ancestor(of: f, matching: find.byType(Glass)).first;
      expect(tester.element(glass(find.byType(WeatherBadge))), tester.element(glass(find.byTooltip('Search all tools'))), reason: 'one container');
      await tester.tap(find.byTooltip('Search all tools'));
      await settle(tester);
      expect(find.byType(SearchScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    for (final (code, feels) in const [(0, 41.0), (3, 27.0), (45, 9.0), (63, 24.0), (95, 25.0), (73, -3.0)]) {
      testWidgets('code $code fits a small phone with large text, and moves', (tester) async {
        await open(
          tester,
          () => forecast(DateTime.now(), code: code, feels: feels, day: code != 3),
          size: const Size(320, 600),
          text: 1.5,
          still: false,
          language: ReplyLanguage.tamil,
        );
        await tester.ensureVisible(find.byIcon(Icons.my_location_rounded));
        await tester.pump(const Duration(milliseconds: 300));
        await tester.tap(find.byIcon(Icons.my_location_rounded));
        await settle(tester);
        tester.state<ScrollableState>(find.descendant(of: find.byType(ListView).last, matching: find.byType(Scrollable)).first).position.jumpTo(0);
        await tester.pump();
        expect(find.text('Hyderabad'), findsOneWidget, reason: 'the city has its own row');
        expect(tester.getTopLeft(find.text('Necklace Road')).dy, greaterThanOrEqualTo(tester.getBottomLeft(find.text('Hyderabad')).dy));
        final painter = tester.widgetList<CustomPaint>(find.byType(CustomPaint)).map((c) => c.painter).whereType<SkyPainter>().firstWhere((s) => s.sky == Sky.of(code));
        final before = painter.seconds.value;
        await tester.pump(const Duration(seconds: 1));
        expect(tester.widgetList<CustomPaint>(find.byType(CustomPaint)).map((c) => c.painter).whereType<SkyPainter>().any((s) => s.seconds.value > before), isTrue);
        for (var i = 0; i < 14; i++) {
          await tester.drag(find.byType(ListView).last, const Offset(0, -350), warnIfMissed: false);
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(find.text(const WeatherTexts(ReplyLanguage.tamil).note), findsOneWidget);
        await tester.scrollUntilVisible(find.text('Open-Meteo.com'), 200, scrollable: find.byType(Scrollable).first);
        expect(find.text('Open-Meteo.com'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    for (final grant in [true, false]) {
      testWidgets('the opening screen asks for the location once, ${grant ? 'granted' : 'refused'}', (tester) async {
        final places = _Asked()..answer = grant;
        final env = (await tester.runAsync(() => createEnv(noIsolate: true, places: places, web: MockClient((_) async => answer(forecast(DateTime.now()))))))!;
        addTearDown(env.close);
        await tester.runAsync(() => env.services.assistant.chooseLanguage(ReplyLanguage.english));
        await tester.pumpWidget(MaviqApp(services: env.services));
        var explained = false;
        for (var i = 0; i < 40 && places.asked == 0; i++) {
          await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 2)));
          await tester.pump(const Duration(milliseconds: 100));
          if (places.asked == 0 && find.textContaining('To show the weather where you are').evaluate().isNotEmpty) explained = true;
        }
        expect(places.asked, 1);
        expect(explained, isTrue, reason: 'the reason comes before the question');
        for (var i = 0; i < 20; i++) {
          await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 5)));
          await tester.pump(const Duration(milliseconds: 200));
        }
        expect(find.text('Make Life Smarter'), findsNothing, reason: 'the app opened');
        expect(env.services.weather.allowed, grant);
        expect(env.services.weather.weather != null, grant);
        expect(await tester.runAsync(env.services.weather.shouldAsk), isFalse, reason: 'never again by itself');
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      });
    }

    testWidgets('pulling Home down reads everything again', (tester) async {
      var asked = 0;
      final env = (await tester.runAsync(
        () => createEnv(
          noIsolate: true,
          web: MockClient((_) async {
            asked++;
            return answer(forecast(DateTime.now()));
          }),
        ),
      ))!;
      addTearDown(env.close);
      await tester.runAsync(env.services.weather.allow);
      await tester.pumpWidget(MaviqApp(services: env.services, showSplash: false));
      await settle(tester);
      await tester.pump(const Duration(seconds: 2));
      final before = asked;
      var loaded = 0;
      env.services.transactions.addListener(() => loaded++);
      final top = tester.getTopLeft(find.byTooltip('Search all tools'));
      await tester.fling(find.text('Balance this month'), const Offset(0, 350), 1200);
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(RefreshProgressIndicator), findsOneWidget);
      expect(tester.getTopLeft(find.byTooltip('Search all tools')), top, reason: 'the top stays');
      for (var i = 0; i < 4; i++) {
        await settle(tester);
      }
      expect(asked, before + 1);
      expect(loaded, greaterThan(0));
      expect(find.byType(RefreshProgressIndicator), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('the corner of Home moves once there is weather', (tester) async {
      final env = (await tester.runAsync(() => createEnv(noIsolate: true, web: MockClient((_) async => answer(forecast(DateTime.now(), code: 61))))))!;
      addTearDown(env.close);
      await tester.pumpWidget(MaviqApp(services: env.services, showSplash: false));
      await tester.pumpAndSettle();
      double time() => (tester.widget<CustomPaint>(find.descendant(of: find.byType(SkyScene), matching: find.byType(CustomPaint))).painter! as SkyIconPainter).seconds.value;
      final still = time();
      await tester.pump(const Duration(seconds: 1));
      expect(time(), still);
      await tester.runAsync(env.services.weather.allow);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('26°'), findsOneWidget);
      expect(time(), greaterThan(still));
      final icon = tester.getRect(find.byType(SkyScene)), degrees = tester.getRect(find.text('26°'));
      expect(degrees.left, greaterThanOrEqualTo(icon.right), reason: 'one row');
      expect(degrees.center.dy, closeTo(icon.center.dy, 1));
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('the two characters of every weather take turns', (tester) async {
      expect([0.0, 5.9, 6.1, 11.9, 12.1].map(SkyIconPainter.partner), [false, false, true, true, false]);
      for (final sky in Sky.values) {
        for (final night in [true, false]) {
          final seconds = ValueNotifier<double>(3);
          await tester.pumpWidget(
            Center(
              child: CustomPaint(
                size: const Size.square(40),
                painter: SkyIconPainter(seconds, sky, night: night),
              ),
            ),
          );
          for (var t = 0.0; t < 12; t += 0.25) {
            seconds.value = t;
            await tester.pump();
            expect(tester.takeException(), isNull, reason: '$sky $night $t');
          }
        }
      }
    });

    testWidgets('the sky stands still when the phone removes animations', (tester) async {
      await open(tester, () => forecast(DateTime.now(), code: 61));
      expect(tester.hasRunningAnimations, isFalse);
    });
  });
}
