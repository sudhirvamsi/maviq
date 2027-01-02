import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:maviq/app.dart';
import 'package:maviq/features/assistant/assistant_texts.dart';
import 'package:maviq/features/assistant/models/assistant_state.dart';
import 'package:maviq/features/assistant/models/message_model.dart';
import 'package:maviq/features/assistant/services/regions.dart';
import 'package:maviq/features/assistant/services/similar.dart';
import 'package:maviq/features/assistant/services/hospital_service.dart';
import 'package:maviq/features/assistant/services/symptom_guide.dart';
import 'package:maviq/features/assistant/widgets/problem_grid.dart';
import 'package:maviq/shared/services/place_source.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';

/// In each of the three languages.
final useLocation = find.byWidgetPredicate((w) => w is Text && const ['Use my location', 'నా లొకేషన్ వాడు', 'Na location vadu'].contains(w.data));

const here = Spot(17.4239, 78.4738);

Map<String, Object?> place(String name, double north, {Map<String, String> tags = const {}, String amenity = 'hospital'}) => {
  'type': 'node',
  'lat': here.lat + north,
  'lon': here.lng,
  'tags': {'name': name, 'amenity': amenity, ...tags},
};

final town = [
  place('Far Ortho Centre', 0.03),
  place('City Hospital', 0.002),
  place('Sunshine Bone & Joint Hospital', 0.01, tags: {'phone': '040 23322444;040 1', 'addr:full': 'Main Road, Ameerpet'}),
  place('Surojini Devi Eye Hospital', 0.001),
  place('Smile Clinic', 0.001, amenity: 'dentist'),
  {'type': 'node', 'lat': 1, 'lon': 1, 'tags': <String, String>{}},
];

http.Response answer(List<Object?> list) => http.Response.bytes(utf8.encode(jsonEncode({'elements': list})), 200);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('symptoms', () {
    for (final (text, want) in const [
      ('I have leg pain', Specialty.orthopedic),
      ('naku leg pain ga undhi', Specialty.orthopedic),
      ('naku kallu noppi ga undhi', Specialty.orthopedic),
      ('నాకు కాలు నొప్పిగా ఉంది', Specialty.orthopedic),
      ('నడుము నొప్పి', Specialty.orthopedic),
      ('tala noppi', Specialty.brain),
      ('నాకు తలనొప్పిగా ఉంది', Specialty.brain),
      ('My eyes are burning', Specialty.eye),
      ('పంటి నొప్పి', Specialty.dental),
      ('chevi noppi', Specialty.ent),
      ('kadupu lo noppi', Specialty.stomach),
      ('naku jwaram', Specialty.general),
      ('eye hospital near me', Specialty.eye),
    ]) {
      test(text, () => expect(SymptomGuide.read(text)?.specialty, want));
    }

    test('any hospital', () {
      final need = SymptomGuide.read('నాకు దగ్గరలో మంచి hospitals చూపించు.')!;
      expect(need.specialty, isNull);
      expect(need.emergency, isFalse);
    });
    test('other talk is not about health', () {
      for (final t in ['Hello', 'I will be back in 5 minutes', 'leg day plan', 'cold water', 'this fits me', 'add 500 rupees expense']) {
        expect(SymptomGuide.read(t), isNull, reason: t);
      }
    });
    test('emergencies', () {
      for (final t in ['chest pain', 'gunde noppi', 'గుండె నొప్పి', 'he is unconscious', "I can't breathe", 'snake bite']) {
        expect(SymptomGuide.read(t)?.emergency, isTrue, reason: t);
      }
      expect(SymptomGuide.read('leg pain')!.emergency, isFalse);
    });
    test('language', () {
      expect(SymptomGuide.languageOf('I have leg pain'), ReplyLanguage.english);
      expect(SymptomGuide.languageOf('naku leg pain ga undhi'), ReplyLanguage.romanTelugu);
      expect(SymptomGuide.languageOf('నాకు leg pain'), ReplyLanguage.telugu);
    });
  });

  group('spelling', () {
    for (final (typed, want) in const [
      ('leg pian', Specialty.orthopedic),
      ('lge pain', Specialty.orthopedic),
      ('legpain', Specialty.orthopedic),
      ('nee pain in my kneee', Specialty.orthopedic),
      ('sholder pain', Specialty.orthopedic),
      ('naku kaluu nopii ga undhi', Specialty.orthopedic),
      ('hedache', Specialty.brain),
      ('stomch pain', Specialty.stomach),
      ('kadpu noppi', Specialty.stomach),
      ('fevr', Specialty.general),
      ('jwarm', Specialty.general),
      ('thraot pain', Specialty.ent),
      ('cheast pain', Specialty.heart),
      ('కాలు నొపి', Specialty.orthopedic),
      ('kidny hosptal', Specialty.kidney),
      // By ear, as people with little schooling write.
      ('leg pen', Specialty.orthopedic),
      ('hart pein', Specialty.heart),
      ('hed pen', Specialty.brain),
      ('stamak pen', Specialty.stomach),
      ('naku jaram ochindi', Specialty.general),
      ('kaaal nopi', Specialty.orthopedic),
      ('nadum nopi', Specialty.orthopedic),
      ('gundey nopiga undi', Specialty.heart),
      ('tal nopi', Specialty.brain),
      ('kadupulo nopi', Specialty.stomach),
      ('kaaliki debba tagilindi', Specialty.orthopedic),
      ('pallu noputunnayi', Specialty.dental),
      ('fivar', Specialty.general),
      ('kaf', Specialty.lungs),
      ('chavi nopi', Specialty.ent),
      ('motions avtunnai', Specialty.stomach),
      ('kukka karichindi', Specialty.general),
    ]) {
      test(typed, () {
        final (need, fixed) = SymptomGuide.understand(typed);
        expect(need?.specialty, want, reason: '$fixed');
      });
    }
    test('hospitals, government ones and emergencies', () {
      for (final t in ['haspital near me', 'aspatri ekada undi', 'aspatal', 'dawakhana', 'daktar kavali', 'hospitel']) {
        expect(SymptomGuide.understand(t).$1, isNotNull, reason: t);
      }
      for (final t in ['gorment aspatri', 'sarkari dawakhana', 'govt hospitel', 'prabutva asupatri']) {
        expect(SymptomGuide.understand(t).$1?.government, isTrue, reason: '$t -> ${SymptomGuide.correct(t)}');
      }
      for (final t in ['pamu karichindi', 'oopiri ravatledu', 'aksident ayindi', 'raktam karutundi']) {
        expect(SymptomGuide.understand(t).$1?.emergency, isTrue, reason: '$t -> ${SymptomGuide.correct(t)}');
      }
      expect(SymptomGuide.understand('govermnt hosptal').$1!.government, isTrue);
      expect(SymptomGuide.understand('leg pain govermnt hospital').$1!.government, isTrue);
      expect(SymptomGuide.understand('cheast pain').$1!.emergency, isTrue);
      expect(SymptomGuide.understand('unconcious').$1!.emergency, isTrue);
    });
    test('correct text is left alone', () {
      for (final t in ['leg pain', 'naku leg pain ga undhi', 'నాకు కాలు నొప్పిగా ఉంది', 'My eyes are burning', ...SymptomGuide.phrases]) {
        expect(SymptomGuide.understand(t).$1, isNotNull, reason: t);
        expect(SymptomGuide.understand(t).$2, isNull, reason: t);
      }
    });
    test('other talk does not become an illness', () {
      for (final t in [
        'I paid the bill by hand',
        'good morning',
        'hello',
        'call the bank',
        'what is the time',
        'how are you',
        'book a ticket',
        'send money',
        'note for next week',
        'plan my day',
        'add 500 rupees expense',
        'remind me to walk',
        'baga unnara',
        'I need to paint my house',
        'who are you',
      ]) {
        expect(SymptomGuide.understand(t).$1, isNull, reason: '$t -> ${SymptomGuide.correct(t)}');
      }
    });
    test('similar', () {
      expect(SymptomGuide.similar('leg', 4).first, 'leg pain');
      expect(SymptomGuide.similar('sto', 4).first, 'stomach pain');
      expect(SymptomGuide.similar('naku mokali', 4).first, 'mokalu noppi');
      expect(SymptomGuide.similar('hello', 4), isEmpty);
      expect(Similar.distance('pian', 'pain'), 1);
    });
  });

  group('languages', () {
    for (final l in ReplyLanguage.choices) {
      test('every picture is understood in ${l.name}', () {
        for (final (i, (_, en, _)) in ProblemGrid.problems.indexed) {
          final want = SymptomGuide.read(en)!, got = SymptomGuide.read(ProblemGrid.problem(i, l), l);
          final why = '$en: ${ProblemGrid.problem(i, l)}';
          expect(got, isNotNull, reason: why);
          expect((got!.specialty, got.emergency, got.government), (want.specialty, want.emergency, want.government), reason: why);
          expect(SymptomGuide.understand(ProblemGrid.problem(i, l), l).$2, isNull, reason: why);
        }
      });
      test('${l.name} has every text', () {
        final t = AssistantTexts(l);
        final all = [
          t.title,
          t.page,
          t.stateNote,
          t.callNumber('108'),
          t.help,
          t.typeHere,
          t.another,
          t.searching,
          t.didYouMean,
          t.readAs('x'),
          t.emergency,
          t.askLocation,
          t.locationRefused,
          t.locationOff,
          t.noConnection,
          t.nothingFound,
          t.noGovernment, //
          t.useLocation,
          t.tryAgain,
          t.governmentWord,
          t.governmentTitle,
          t.emergencyWord,
          t.emergencyTitle,
          t.noEmergency,
          t.matchingTitle,
          t.nearbyTitle,
          t.othersTitle,
          t.showAll(7, 5),
          t.ratings,
          t.note,
          t.wider,
          t.savedOn('x'),
          t.call,
          t.map,
          t.all,
          t.search,
          t.similar,
          t.none, //
          t.government('x'), t.government(null), t.found(Specialty.heart, 'x', matching: false), t.found(null, null, matching: false),
        ];
        for (final s in all) {
          expect(s.trim(), isNotEmpty);
          expect(s, isNot(contains('{')));
        }
        expect(t.emergency, allOf(contains('112'), contains('108')));
        expect(t.showAll(7, 5), allOf(contains('7'), contains('5')));
      });
    }

    for (final (l, typed, want) in const [
      (ReplyLanguage.hindi, 'pet me dard hai', Specialty.stomach),
      (ReplyLanguage.hindi, 'sar dard', Specialty.brain),
      (ReplyLanguage.hindi, 'bukhaar hai', Specialty.general),
      (ReplyLanguage.hindi, 'मेरे घुटने में दर्द है', Specialty.orthopedic),
      (ReplyLanguage.hindi, 'बुखर', Specialty.general),
      (ReplyLanguage.hindi, 'बच्चे को बुखार', Specialty.children),
      (ReplyLanguage.tamil, 'enakku kaal vali', Specialty.orthopedic),
      (ReplyLanguage.tamil, 'எனக்கு வயிறு வலிக்குது', Specialty.stomach),
      (ReplyLanguage.kannada, 'hotte novu', Specialty.stomach),
      (ReplyLanguage.malayalam, 'vayaru vedana', Specialty.stomach),
      (ReplyLanguage.marathi, 'माझे पोट दुखते', Specialty.stomach),
      (ReplyLanguage.bengali, 'pet byatha', Specialty.stomach),
      (ReplyLanguage.bengali, 'আমার পেটে ব্যাথা', Specialty.stomach),
      (ReplyLanguage.gujarati, 'pet ma dukhe che', Specialty.stomach),
      (ReplyLanguage.punjabi, 'dhidd peed', Specialty.stomach),
      (ReplyLanguage.odia, 'ମୋ ପେଟ ବିନ୍ଧୁଛି', Specialty.stomach),
      (ReplyLanguage.assamese, 'পেটৰ বিষ', Specialty.stomach),
      (ReplyLanguage.urdu, 'میرے پیٹ میں درد ہے', Specialty.stomach),
      // Whatever language is chosen.
      (ReplyLanguage.tamil, 'leg pain', Specialty.orthopedic),
      (ReplyLanguage.english, 'pet dard', Specialty.stomach),
    ]) {
      test('${l.name}: $typed', () {
        final (need, fixed) = SymptomGuide.understand(typed, l);
        expect(need?.specialty, want, reason: '$fixed');
        expect(need!.emergency, isFalse);
      });
    }

    test('similar ones come in the chosen language', () {
      expect(SymptomGuide.similar('pet', 4, ReplyLanguage.hindi), contains('पेट दर्द'));
      expect(SymptomGuide.similar('தலை', 4, ReplyLanguage.tamil), contains('தலைவலி'));
      expect(SymptomGuide.read('दिल्ली अस्पताल', ReplyLanguage.hindi)!.specialty, isNull);
      expect(SymptomGuide.read('कानपुर अस्पताल', ReplyLanguage.hindi)!.specialty, isNull);
      expect(SymptomGuide.read('এই বিষয়', ReplyLanguage.bengali), isNull);
      expect(SymptomGuide.read('saanp ne kata', ReplyLanguage.hindi)!.emergency, isTrue);
    });

    test('states and their languages', () {
      for (final (state, l) in const [
        ('Tamil Nadu', ReplyLanguage.tamil),
        ('Karnataka', ReplyLanguage.kannada),
        ('Uttar Pradesh', ReplyLanguage.hindi),
        ('Andhra Pradesh', ReplyLanguage.telugu),
        ('West Bengal', ReplyLanguage.bengali), //
        ('Himachal Pradesh', ReplyLanguage.hindi), ('Arunachal Pradesh', ReplyLanguage.english), ('Jammu and Kashmir', ReplyLanguage.urdu), ('Texas', null), (null, null),
      ]) {
        expect(Regions.ofState(state), l, reason: state);
      }
      expect(Regions.nearest(const Spot(13.0, 80.2)), ReplyLanguage.tamil);
      expect(Regions.nearest(const Spot(28.6, 77.2)), ReplyLanguage.hindi);
      expect(Regions.nearest(const Spot(51.5, -0.1)), isNull);
    });
  });

  group('hospitals', () {
    late SharedPreferences prefs;
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
    });

    test('puts the right kind first and leaves out the wrong ones', () async {
      final sent = <String>[];
      final r = await HospitalService(
        prefs,
        client: MockClient((q) async {
          sent.add(q.bodyFields['data']!);
          return answer(town);
        }),
      ).near(here, specialty: Specialty.orthopedic);
      expect(r.matching.map((h) => h.name), ['Sunshine Bone & Joint Hospital', 'Far Ortho Centre']);
      expect(r.others.map((h) => h.name), ['City Hospital']);
      expect(r.matching.first.phone, '040 23322444');
      expect(r.matching.first.metres, closeTo(1110, 20));
      expect(sent.single, contains('around:5500,17.424,78.474'));
      expect(sent.single, isNot(contains('ortho')));
    });

    // Around a real user: the district hospital was in the data but not on the screen.
    final city = [
      for (var i = 0; i < 5; i++) place('Private Clinic $i', 0.001 + i / 10000),
      for (var i = 0; i < 6; i++) place('Ortho $i', 0.012),
      place('Urban Health Centre, Anand Nagar', 0.004),
      place('District Hospital,Rajahmundry', 0.008),
      place('Sri Poorna Primary Hospital', 0.003),
      place('Government Eye Hospital', 0.002),
      place('King George Hospital', 0.02, tags: {'operator:type': 'government'}),
      place('Community Health Centre Trust', 0.001, tags: {'operator:type': 'private'}),
    ];
    Future<HospitalResult> inCity(Specialty? s, {bool only = false}) => HospitalService(prefs, client: MockClient((_) async => answer(city))).near(here, specialty: s, governmentOnly: only);

    test('always shows the government hospitals, also from the saved list', () async {
      for (var i = 0; i < 2; i++) {
        final r = await inCity(Specialty.orthopedic);
        expect(r.government.map((h) => h.name), ['District Hospital,Rajahmundry', 'King George Hospital']);
        expect(r.matching, hasLength(5));
        expect(r.others.map((h) => h.name), isNot(contains('District Hospital,Rajahmundry')));
      }
      expect((await inCity(Specialty.general)).government.map((h) => h.name), contains('Urban Health Centre, Anand Nagar'));
    });

    test('has every hospital within 5 km, nearest first, and none beyond', () async {
      final r = await HospitalService(prefs, client: MockClient((_) async => answer([...city, place('Beyond', 0.047)]))).near(here, specialty: Specialty.orthopedic);
      expect(r.all, hasLength(city.length));
      expect(r.radius, 5000);
      for (var i = 1; i < r.all.length; i++) {
        expect(r.all[i].metres, greaterThanOrEqualTo(r.all[i - 1].metres));
      }
    });

    test('a failed wider search is not reported as no hospital', () async {
      final s = HospitalService(prefs, client: MockClient((q) async => q.bodyFields['data']!.contains('around:5500') ? answer([]) : throw const SocketException('offline')));
      await expectLater(s.near(here), throwsA(anything));
    });

    test('only government hospitals when asked for', () async {
      final r = await inCity(null, only: true);
      expect(r.government.map((h) => h.name), ['Government Eye Hospital', 'Urban Health Centre, Anand Nagar', 'District Hospital,Rajahmundry', 'King George Hospital']);
      expect([...r.matching, ...r.others], isEmpty);
      for (final t in ['goverment hospital', 'naku daggaralo govt hospital chupinchu', 'prabhutva aasupatri', 'ప్రభుత్వ ఆసుపత్రి']) {
        expect(SymptomGuide.read(t)?.government, isTrue, reason: t);
      }
      expect(SymptomGuide.read('leg pain')!.government, isFalse);
      expect(SymptomGuide.read('government job'), isNull);
    });

    test('emergency hospitals come first in an emergency', () async {
      final list = [
        place('Corner Clinic', 0.001, amenity: 'clinic'),
        place('Eye Hospital', 0.001, tags: {'emergency': 'yes'}),
        place('Primary Health Centre', 0.001),
        place('Plain Hospital', 0.003),
        place('City Trauma Centre', 0.01),
        place('Care Hospital', 0.02, tags: {'emergency': 'yes'}),
        place('Day Emergency Hospital', 0.002, tags: {'emergency': 'no'}),
      ];
      final s = HospitalService(prefs, client: MockClient((_) async => answer(list)));
      for (var i = 0; i < 2; i++) {
        final r = await s.near(here, urgent: true);
        expect(r.emergency.map((h) => h.name), ['City Trauma Centre', 'Care Hospital'], reason: 'also from the saved list');
        expect(r.government, isEmpty);
        expect(r.others.map((h) => h.name), ['Day Emergency Hospital', 'Plain Hospital']);
      }
      expect((await s.near(here)).emergency, isEmpty);
      expect((await s.near(here, specialty: Specialty.eye, urgent: true)).emergency.first.name, 'Eye Hospital');
    });

    test('in an emergency a hospital further away comes before a clinic', () async {
      final near = place('Corner Clinic', 0.001, amenity: 'clinic');
      HospitalService service(List<Object?> far) => HospitalService(prefs, client: MockClient((q) async => answer([near, if (q.bodyFields['data']!.contains('around:20500')) ...far])));
      expect((await service([place('Far Hospital', 0.1)]).near(here, urgent: true)).others.single.name, 'Far Hospital');
      await prefs.clear();
      expect((await service([]).near(here, urgent: true)).others.single.name, 'Corner Clinic');
    });

    test('emergency words', () {
      for (final t in ['emergency', 'emergency hospital', 'emergancy hospitel', 'emarjensi aspatri', 'ambulance kavali', 'అత్యవసర ఆసుపత్రి']) {
        expect(SymptomGuide.understand(t).$1?.emergency, isTrue, reason: '$t -> ${SymptomGuide.correct(t)}');
      }
    });

    test('looks further only when nothing is close', () async {
      final radii = <String>[];
      final r = await HospitalService(
        prefs,
        client: MockClient((q) async {
          final radius = RegExp(r'around:(\d+)').firstMatch(q.bodyFields['data']!)!.group(1)!;
          radii.add(radius);
          return answer([if (radius == '20500') place('Far Heart Institute', 0.1)]);
        }),
      ).near(here, specialty: Specialty.heart);
      expect(radii, ['5500', '20500']);
      expect(r.radius, 20000);
      expect(r.matching.single.name, 'Far Heart Institute');
    });

    test('uses the saved list offline, but not for another town', () async {
      var online = true;
      var now = DateTime(2027, 1, 2);
      final s = HospitalService(prefs, now: () => now, client: MockClient((_) async => online ? answer(town) : throw const SocketException('offline')));
      expect((await s.near(here, specialty: Specialty.orthopedic)).savedAt, isNull);
      online = false;
      now = DateTime(2027, 1, 9);
      final again = await s.near(here, specialty: Specialty.orthopedic);
      expect(again.savedAt, DateTime(2027, 1, 2));
      expect(again.matching, hasLength(2));
      await expectLater(s.near(const Spot(16.5, 80.6)), throwsA(anything));
    });

    test('a server that ran out of time is not an empty town', () async {
      final s = HospitalService(prefs, client: MockClient((_) async => http.Response('{"elements":[],"remark":"runtime error: timed out"}', 200)));
      await expectLater(s.near(here), throwsA(anything));
    });
  });

  group('screen', () {
    setUpAll(() async {
      await initializeDateFormatting();
      await (FontLoader('LexendExa')..addFont(File('assets/fonts/LexendExa.ttf').readAsBytes().then(ByteData.sublistView))).load();
      await (FontLoader('PlusJakartaSans')..addFont(File('assets/fonts/PlusJakartaSans.ttf').readAsBytes().then(ByteData.sublistView))).load();
    });

    Future<void> settle(WidgetTester tester) async {
      for (var i = 0; i < 6; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 15)));
        await tester.pump(const Duration(milliseconds: 300));
      }
    }

    Future<TestEnv> open(WidgetTester tester, {FakePlaces? places, http.Client? web, ReplyLanguage? language = ReplyLanguage.english, Size size = const Size(400, 850), double text = 1}) async {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      tester.platformDispatcher
        ..accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true)
        ..textScaleFactorTestValue = text;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      final env = (await tester.runAsync(() => createEnv(noIsolate: true, places: places, web: web ?? MockClient((_) async => answer(town)))))!;
      addTearDown(env.close);
      if (language != null) await tester.runAsync(() => env.services.assistant.chooseLanguage(language));
      await tester.pumpWidget(MaviqApp(services: env.services, showSplash: false));
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.text('Hospital Finder'));
      await settle(tester);
      return env;
    }

    Future<void> say(WidgetTester tester, String text) async {
      await tester.enterText(find.byType(TextField), text);
      await tester.tap(find.byTooltip('Send'));
      await settle(tester);
    }

    testWidgets('leg pain: asks for the location first, then lists bone hospitals', (tester) async {
      var asked = 0;
      final places = FakePlaces()..allowed = true;
      final env = await open(
        tester,
        places: places,
        web: MockClient((_) async {
          asked++;
          return answer(town);
        }),
      );
      await say(tester, 'naku leg pain ga undhi');
      expect(asked, 0);
      await tester.tap(useLocation);
      await settle(tester);
      expect(asked, 1);
      final last = env.services.assistant.messages.last;
      expect(last.text, contains('Necklace Road, Hyderabad'));
      expect(last.hospitals!.matching.first.name, 'Sunshine Bone & Joint Hospital');
      expect(env.services.assistant.state, AssistantState.idle);
      expect(find.text('Sunshine Bone & Joint Hospital').hitTestable(), findsOneWidget, reason: 'the nearest is in view');
      await say(tester, 'knee pain');
      expect(useLocation, findsNothing);
      expect(asked, 1, reason: 'the list of today is used again');
    });

    testWidgets('all hospitals open in a list that can be searched and filtered', (tester) async {
      final many = [for (var i = 1; i < 40; i++) place('Clinic number $i', i * 0.001), place('District Hospital', 0.0405), place('Ortho Centre', 0.041)];
      await open(tester, web: MockClient((_) async => answer(many)));
      await say(tester, 'leg pain');
      await tester.tap(useLocation);
      await settle(tester);
      expect(find.text('District Hospital').hitTestable(), findsOneWidget);
      await tester.ensureVisible(find.text('Show all 41 within 5 km'));
      await settle(tester);
      await tester.tap(find.text('Show all 41 within 5 km'));
      await settle(tester);
      expect(find.text('Clinic number 1').hitTestable(), findsOneWidget);
      await tester.tap(find.text('Government (1)'));
      await settle(tester);
      expect(find.text('District Hospital').hitTestable(), findsOneWidget);
      expect(find.text('Clinic number 1').hitTestable(), findsNothing);
      await tester.tap(find.text('All (41)'));
      await tester.enterText(find.byType(TextField).hitTestable(), 'number 39');
      await settle(tester);
      expect(find.text('Clinic number 39').hitTestable(), findsOneWidget);
      await tester.enterText(find.byType(TextField).hitTestable(), 'distirct hosptal');
      await settle(tester);
      expect(find.text('District Hospital').hitTestable(), findsOneWidget);
      expect(find.text('No exact match. Similar names:'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a new message comes into view after a long list', (tester) async {
      final many = [for (var i = 1; i < 9; i++) place('Ortho $i', i * 0.001)];
      await open(tester, web: MockClient((_) async => answer(many)));
      await say(tester, 'leg pain');
      await tester.tap(useLocation);
      await settle(tester);
      expect(find.text('Ortho 1').hitTestable(), findsOneWidget);
      await say(tester, 'hello');
      expect(find.text('hello').hitTestable(), findsOneWidget);
      await say(tester, 'knee pain');
      expect(find.text('Ortho 1').hitTestable(), findsOneWidget);
    });

    testWidgets('refused location and no connection say so', (tester) async {
      final places = FakePlaces()..allowed = false;
      final env = await open(tester, places: places, web: MockClient((_) async => throw const SocketException('offline')));
      await say(tester, 'I have leg pain');
      await tester.tap(useLocation);
      await settle(tester);
      expect(places.asked, 1);
      expect(env.services.assistant.messages.last.text, startsWith('I cannot search nearby'));
      places.allowed = true;
      await tester.tap(useLocation);
      await settle(tester);
      expect(env.services.assistant.messages.last.action, MessageAction.retry);
      expect(find.text('Try again'), findsOneWidget);
    });

    testWidgets('chest pain offers the ambulance at once', (tester) async {
      await open(tester);
      await say(tester, 'గుండె నొప్పి');
      expect(find.text('Call 108'), findsOneWidget);
      expect(find.text('Call 112'), findsOneWidget);
      await tester.tap(useLocation);
      await settle(tester);
      expect(find.text('Call 108').hitTestable(), findsOneWidget, reason: 'stays above the hospitals');
    });

    testWidgets('a misspelt complaint is understood, and the user sees how', (tester) async {
      final env = await open(tester);
      await say(tester, 'naku leg pian ga undhi');
      expect(find.text('"naku leg pain ga undhi" ani artham chesukunnanu.'), findsOneWidget);
      await tester.tap(useLocation);
      await settle(tester);
      expect(env.services.assistant.messages.last.hospitals!.matching.first.name, 'Sunshine Bone & Joint Hospital');
    });

    testWidgets('a tap on a picture is enough, and everything answers in Telugu', (tester) async {
      await open(tester, language: ReplyLanguage.telugu);
      await tester.ensureVisible(find.text('కాలు నొప్పి'));
      await settle(tester);
      await tester.tap(find.text('కాలు నొప్పి'));
      await settle(tester);
      await tester.tap(find.text('నా లొకేషన్ వాడు'));
      await settle(tester);
      expect(find.text('ఈ సమస్యకు హాస్పిటల్స్'), findsOneWidget);
    });

    testWidgets('the pictures can be in English', (tester) async {
      await open(tester);
      expect(find.text('Leg pain'), findsOneWidget);
      for (final (_, en, te) in ProblemGrid.problems) {
        expect(SymptomGuide.read(en), isNotNull, reason: en);
        expect(SymptomGuide.read(te), isNotNull, reason: te);
        expect(SymptomGuide.read(te)!.specialty, SymptomGuide.read(en)!.specialty, reason: te);
      }
    });

    testWidgets('the language follows the state, until it is chosen by hand', (tester) async {
      final places = FakePlaces()..state = 'Tamil Nadu';
      final env = await open(tester, places: places, language: null);
      final a = env.services.assistant;
      expect(find.text('ગુજરાતી'), findsOneWidget, reason: 'asks first');
      await tester.tap(find.text('Use my location'));
      await settle(tester);
      expect(a.language, ReplyLanguage.tamil);
      expect(find.text('கால் வலி'), findsOneWidget);
      places.state = 'Kerala';
      await tester.runAsync(a.refreshLanguage);
      expect(a.language, ReplyLanguage.malayalam);
      await settle(tester);
      await tester.tap(find.text('മലയാളം'));
      await settle(tester);
      await tester.ensureVisible(find.text('हिन्दी'));
      await settle(tester);
      await tester.tap(find.text('हिन्दी'));
      await settle(tester);
      expect(find.text('पैर दर्द'), findsOneWidget);
      places.state = 'Karnataka';
      await tester.runAsync(a.refreshLanguage);
      expect(a.language, ReplyLanguage.hindi, reason: 'chosen by hand');
    });

    testWidgets('a new language changes what is already on the screen', (tester) async {
      final env = await open(tester);
      Future<void> choose(String from, String to) async {
        await tester.tap(find.text(from));
        await settle(tester);
        await tester.ensureVisible(find.text(to).last);
        await settle(tester);
        await tester.tap(find.text(to).last);
        await settle(tester);
      }

      await tester.ensureVisible(find.text('Chest pain'));
      await settle(tester);
      await tester.tap(find.text('Chest pain'));
      await settle(tester);
      await choose('English', 'हिन्दी');
      expect(env.services.assistant.messages.map((m) => m.text), [
        'सीने में दर्द',
        const AssistantTexts(ReplyLanguage.hindi).emergency,
        const AssistantTexts(ReplyLanguage.hindi).askLocation,
      ]);
      expect(find.text('पास के अस्पताल').hitTestable(), findsOneWidget, reason: 'the title of the page');
      expect(find.text('108 · कॉल करें'), findsOneWidget);
      await tester.tap(find.text('मेरी लोकेशन लें'));
      await settle(tester);
      expect(env.services.assistant.messages.last.language, ReplyLanguage.hindi);
      await choose('हिन्दी', 'తెలుగు');
      final last = env.services.assistant.messages.last;
      expect(last.text, contains('గుండె'));
      expect(last.hospitals!.isEmpty, isFalse, reason: 'the list stays');
      expect(find.text('దగ్గరలోని హాస్పిటల్స్'), findsWidgets);
      await choose('తెలుగు', 'English');
      expect(env.services.assistant.messages.first.text, 'Chest pain');
      await say(tester, 'qwxz');
      await choose('English', 'தமிழ்');
      expect(env.services.assistant.messages.last.suggestions, contains('கால் வலி'));
      expect(tester.takeException(), isNull);
    });

    testWidgets('without a location a language can still be chosen', (tester) async {
      final env = await open(tester, places: FakePlaces()..allowed = false, language: null);
      await tester.tap(find.text('Use my location'));
      await settle(tester);
      expect(env.services.assistant.chosenLanguage, isNull);
      await tester.ensureVisible(find.text('اردو'));
      await settle(tester);
      await tester.tap(find.text('اردو'));
      await settle(tester);
      await say(tester, 'سر درد');
      expect(find.text('میری لوکیشن استعمال کریں'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('similar complaints are offered while typing and when not understood', (tester) async {
      final env = await open(tester);
      await tester.enterText(find.byType(TextField), 'kne');
      await tester.pump();
      expect(find.widgetWithText(ActionChip, 'knee pain'), findsOneWidget);
      await say(tester, 'leg');
      expect(env.services.assistant.messages.last.text, startsWith('I did not fully understand'));
      await tester.tap(find.widgetWithText(ActionChip, 'leg pain'));
      await settle(tester);
      expect(useLocation, findsOneWidget);
      await say(tester, 'qwxz');
      expect(env.services.assistant.messages.last.suggestions, contains('fever'));
    });

    testWidgets('clearing drops a late answer', (tester) async {
      final env = await open(tester);
      await say(tester, 'hello');
      expect(env.services.assistant.messages, hasLength(2));
      await tester.tap(find.text('Another problem'));
      await settle(tester);
      expect(env.services.assistant.messages, isEmpty);
      expect(find.text('Leg pain'), findsOneWidget, reason: 'back to the pictures');
    });

    testWidgets('a full conversation fits a small phone with large text', (tester) async {
      await open(tester, size: const Size(320, 600), text: 1.5);
      await say(tester, 'I have leg pain');
      await tester.ensureVisible(useLocation);
      await settle(tester);
      await tester.tap(useLocation);
      await settle(tester);
      for (var i = 0; i < 8; i++) {
        await tester.drag(find.byType(ListView).last, const Offset(0, 300), warnIfMissed: false);
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(tester.takeException(), isNull);
    });
  });
}
