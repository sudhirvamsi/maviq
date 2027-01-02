import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/database/app_database.dart';
import 'core/widgets/live_blur.dart';
import 'core/widgets/system_glass.dart';
import 'shared/services/app_services.dart';
import 'shared/services/app_update.dart';
import 'shared/services/background.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(['Plus Jakarta Sans'], await rootBundle.loadString('assets/fonts/OFL.txt'));
    yield LicenseEntryWithLineBreaks(['Lexend Exa'], await rootBundle.loadString('assets/fonts/OFL-LexendExa.txt'));
    // The hospital list must be credited somewhere in the app.
    yield const LicenseEntryWithLineBreaks(['Open-Meteo'], 'Weather data by Open-Meteo.com, available under the Creative Commons Attribution 4.0 licence (CC BY 4.0).\n\nhttps://open-meteo.com/');
    yield const LicenseEntryWithLineBreaks(['OpenStreetMap'], 'Map and hospital data © OpenStreetMap contributors, available under the Open Database License (ODbL).\n\nhttps://www.openstreetmap.org/copyright');
  });
  await initializeDateFormatting();
  final prefs = await SharedPreferences.getInstance();
  LiveBlur.instance.start(prefs);
  SystemGlass.instance.start();
  final services = AppServices(database: AppDatabase(), prefs: prefs);
  runApp(MaviqApp(services: services));

  // The app is usable without any of the following, so nothing here blocks it.
  await services.loadAll();
  services.detection.start();
  String? launched;
  try {
    await services.notifications.init(onOpen: (id) => openToolFromNotification(services, id), onDone: services.reminderDone);
    launched = await services.notifications.launchTool();
    if (launched != null) openToolFromNotification(services, launched);
    await services.scheduler.refresh();
  } catch (e, s) {
    debugPrint('Notifications unavailable: $e\n$s');
  }
  await services.walking.start();
  try {
    await registerBackgroundWork();
  } catch (e, s) {
    debugPrint('Background work unavailable: $e\n$s');
  }
  // Not in the way of a reminder that was just answered.
  if (launched == null) await offerUpdate();
}
