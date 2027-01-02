import 'dart:async';
import 'dart:io';

import 'package:maviq/core/database/app_database.dart';
import 'package:maviq/core/l10n/l10n.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:maviq/features/accounts/card_vault.dart';
import 'package:maviq/features/assistant/services/hospital_service.dart';
import 'package:maviq/features/detection/inbox.dart';
import 'package:maviq/features/weather/weather.dart';
import 'package:maviq/shared/services/app_lock.dart';
import 'package:maviq/shared/services/app_services.dart';
import 'package:maviq/shared/services/notification_service.dart';
import 'package:maviq/shared/services/place_source.dart';
import 'package:maviq/shared/services/reminder_planner.dart';
import 'package:maviq/shared/services/step_source.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class FakeSink implements ReminderSink {
  List<PlannedReminder> scheduled = [];
  final shown = <PlannedReminder>[];

  @override
  Future<void> replaceAll(List<PlannedReminder> reminders, L10n l10n) async => scheduled = reminders;
  @override
  Future<void> showNow(PlannedReminder reminder, L10n l10n) async => shown.add(reminder);

  bool Function(int id)? answered;
  @override
  Future<void> dismiss(bool Function(int id) answered) async => this.answered = answered;
}

class FakeSteps implements StepSource {
  bool allowed = false, sensor = true;

  /// The phone's since-boot counter. Null stays silent until the next [walk].
  int? count = 1000;
  final _live = StreamController<int>.broadcast(sync: true);

  void walk(int steps) => _live.add(count = (count ?? 0) + steps);

  @override
  Future<bool> hasPermission() async => allowed;
  @override
  Future<bool> requestPermission() async => allowed;
  @override
  Stream<int> counter() => Stream.multi((c) {
    if (!sensor) return c.addError(StateError('no sensor'));
    if (count != null) c.add(count!);
    final sub = _live.stream.listen(c.add);
    c.onCancel = sub.cancel;
  });
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakePlaces implements PlaceSource {
  bool allowed = true;
  Spot? at = const Spot(17.4239, 78.4738);
  String? name = 'Necklace Road, Hyderabad';
  final _way = StreamController<TrackPoint>.broadcast(sync: true);
  bool get tracking => _way.hasListener;
  void move(double lat, double lng, DateTime when, {double accuracy = 8}) => _way.add(TrackPoint(Spot(lat, lng), when, accuracy));
  @override
  Stream<TrackPoint> track() => _way.stream;
  @override
  Future<bool> hasPermission() async => allowed;
  int asked = 0;
  @override
  Future<bool> requestPermission({bool settings = true}) async {
    asked++;
    return allowed;
  }
  @override
  Future<Spot?> here() async => allowed ? at : null;
  String? state = 'Telangana';
  @override
  Future<String?> stateOf(Spot s) async => state;
  @override
  Future<String?> nameOf(Spot s) async => name;
}

class FakeNotifications extends NotificationService {
  @override
  Future<bool> allowed() async => true;
  @override
  Future<bool> exactAllowed() async => true;
  @override
  Future<bool> batterySaved() async => false;
  @override
  Future<bool> hasAutostart() async => false;
}

class FakeSecrets implements SecretStore {
  final values = <String, String>{};
  @override
  Future<Map<String, String>> readAll() async => {...values};
  @override
  Future<String?> read(String key) async => values[key];
  @override
  Future<void> write(String key, String value) async => values[key] = value;
  @override
  Future<void> delete(String key) async => values.remove(key);
}

class FakeDevice extends DeviceAuth {
  bool biometrics = false, answer = false, screenLock = true;
  @override
  Future<bool> hasBiometrics() async => biometrics;
  @override
  Future<bool> hasScreenLock() async => screenLock;
  @override
  Future<bool> check(L10n l10n, {required String reason, required bool biometricOnly}) async => answer;
}

/// The app's side of the inbox with a plain folder instead of Android.
class FakeInbox extends BankInbox {
  FakeInbox(this.dir);
  final Directory dir;
  InboxStatus now = const InboxStatus();
  int opened = 0;
  @override
  void onArrival(void Function() run) {}
  @override
  Future<InboxStatus> status() async => now;
  @override
  Future<void> configure({required bool on, required bool apps, required bool email, Set<String> offApps = const {}}) async =>
      now = InboxStatus(allowed: now.allowed, on: on, apps: apps, email: email, connected: now.connected, smsApp: now.smsApp, seen: now.seen, found: now.found, hidden: now.hidden, offApps: offApps);
  @override
  Future<void> openAccessSettings() async => opened++;
  @override
  Future<Directory> folder() async => dir;
}

class TestEnv {
  TestEnv(this.dir, this.services, this.sink, this.inbox, this.secrets, this.device);
  final FakeSecrets secrets;
  final FakeDevice device;
  final FakeInbox inbox;
  final Directory dir;
  final AppServices services;
  final FakeSink sink;

  Future<void> close() async {
    await services.database.close();
    // SQLite may still be removing its journal file at this moment.
    for (var i = 0; ; i++) {
      try {
        return dir.deleteSync(recursive: true);
      } on FileSystemException {
        if (i == 20) rethrow;
        sleep(const Duration(milliseconds: 10));
      }
    }
  }
}

/// A real SQLite file in a temp folder. [noIsolate] is needed in widget tests,
/// whose fake clock never delivers messages from another isolate.
Future<TestEnv> createEnv({Map<String, Object> prefs = const {'welcomed': true, 'messages_asked': true, 'apps_asked': true}, bool noIsolate = false, FakeSteps? steps, FakePlaces? places, http.Client? web}) async {
  sqfliteFfiInit();
  SharedPreferences.setMockInitialValues(prefs);
  final dir = Directory.systemTemp.createTempSync('mana_test');
  final sink = FakeSink();
  final secrets = FakeSecrets(), device = FakeDevice();
  final inbox = FakeInbox(Directory('${dir.path}/inbox')..createSync());
  final services = AppServices(
    inbox: inbox,
    secrets: secrets,
    database: AppDatabase(path: '${dir.path}/test.db', factory: noIsolate ? databaseFactoryFfiNoIsolate : databaseFactoryFfi),
    prefs: await SharedPreferences.getInstance(),
    hospitals: HospitalService(await SharedPreferences.getInstance(), client: web ?? MockClient((_) async => http.Response('offline', 503))),
    weatherService: WeatherService(client: web ?? MockClient((_) async => http.Response('offline', 503))),
    notifications: FakeNotifications(),
    sink: sink,
    stepSource: steps ?? FakeSteps(),
    placeSource: places ?? FakePlaces(),
    documentsDir: () async => dir,
    lock: AppLock(await SharedPreferences.getInstance(), device: device, inline: true),
  );
  await services.loadAll();
  return TestEnv(dir, services, sink, inbox, secrets, device);
}
