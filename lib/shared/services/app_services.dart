import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/database/app_database.dart';
import '../../features/accounts/bank_account_provider.dart';
import '../../features/accounts/bank_account_repository.dart';
import '../../features/accounts/card_vault.dart';
import '../../features/assistant/assistant_provider.dart';
import '../../features/assistant/services/hospital_service.dart';
import '../../features/birthdays/birthday_provider.dart';
import '../../features/birthdays/birthday_repository.dart';
import '../../features/budgets/budget_provider.dart';
import '../../features/budgets/budget_repository.dart';
import '../../features/calculators/calculation_provider.dart';
import '../../features/calculators/calculation_repository.dart';
import '../../features/detection/detection_provider.dart';
import '../../features/detection/detection_repository.dart';
import '../../features/detection/inbox.dart';
import '../../features/expenses/transaction_provider.dart';
import '../../features/expenses/transaction_repository.dart';
import '../../features/health/health_profile_provider.dart';
import '../../features/health/health_profile_repository.dart';
import '../../features/health_notes/health_note_provider.dart';
import '../../features/health_notes/health_note_repository.dart';
import '../../features/loans/loan_provider.dart';
import '../../features/loans/loan_repository.dart';
import '../../features/medicine/medicine.dart';
import '../../features/medicine/medicine_provider.dart';
import '../../features/medicine/medicine_repository.dart';
import '../../features/notes/note_provider.dart';
import '../../features/notes/note_repository.dart';
import '../../features/payments/payment_provider.dart';
import '../../features/payments/payment_repository.dart';
import '../../features/savings/savings_provider.dart';
import '../../features/savings/savings_repository.dart';
import '../../features/shopping/shopping_provider.dart';
import '../../features/shopping/shopping_repository.dart';
import '../../features/todo/todo_provider.dart';
import '../../features/todo/todo_repository.dart';
import '../../features/walking/step_repository.dart';
import '../../features/walking/walking_provider.dart';
import '../../features/water/water_provider.dart';
import '../../features/water/water_repository.dart';
import '../../features/weather/weather.dart';
import '../../features/weather/weather_provider.dart';
import '../../features/weight/weight_provider.dart';
import '../../features/weight/weight_repository.dart';
import '../providers/crud_provider.dart';
import '../providers/favorites_provider.dart';
import '../providers/settings_provider.dart';
import 'app_lock.dart';
import 'backup_service.dart';
import 'notification_service.dart';
import 'reminder_planner.dart';
import 'reminder_scheduler.dart';
import 'share_service.dart';
import 'place_source.dart';
import 'step_source.dart';

/// Builds every service and provider once and wires them together.
class AppServices {
  AppServices({
    required this.database,
    required SharedPreferences prefs,
    NotificationService? notifications,
    ReminderSink? sink,
    StepSource? stepSource,
    PlaceSource? placeSource,
    Future<Directory> Function()? documentsDir,
    AppLock? lock,
    BankInbox? inbox,
    SecretStore? secrets,
    HospitalService? hospitals,
    WeatherService? weatherService,
  }) : notifications = notifications ?? NotificationService(),
       lock = lock ?? AppLock(prefs),
       settings = SettingsProvider(prefs) {
    final target = sink ?? this.notifications;
    scheduler = ReminderScheduler(database, prefs, target);
    void remind() => scheduler.refresh();
    notes = NoteProvider(NoteRepository(database));
    shopping = ShoppingProvider(ShoppingRepository(database));
    todos = TodoProvider(TodoRepository(database), onChanged: remind);
    birthdays = BirthdayProvider(BirthdayRepository(database), onChanged: remind);
    medicines = MedicineProvider(MedicineRepository(database), onChanged: remind, onMarked: (id, at) => target.dismiss(doseReminderIds(id, at).contains));
    transactions = TransactionProvider(TransactionRepository(database));
    accounts = BankAccountProvider(BankAccountRepository(database), transactions, CardVault(secrets ?? SecretStore()));
    payments = PaymentProvider(PaymentRepository(database), transactions, onChanged: remind);
    detection = DetectionProvider(
      DetectionRepository(database),
      inbox ?? BankInbox(),
      onAdded: () async {
        await Future.wait([accounts.load(), transactions.load(), payments.load()]);
        remind();
      },
    );
    budgets = BudgetProvider(BudgetRepository(database), transactions, prefs, target);
    savings = SavingsProvider(SavingsRepository(database));
    loans = LoanProvider(LoanRepository(database));
    profile = HealthProfileProvider(HealthProfileRepository(database));
    water = WaterProvider(
      WaterRepository(database),
      onChanged: () {
        target.dismiss(isWaterId);
        remind();
      },
    );
    final places = placeSource ?? PlaceSource();
    walking = WalkingProvider(StepRepository(database), stepSource ?? StepSource(), profile, places);
    assistant = AssistantProvider(prefs, places, hospitals ?? HospitalService(prefs));
    weather = WeatherProvider(prefs, places, weatherService ?? WeatherService());
    weights = WeightProvider(WeightRepository(database));
    healthNotes = HealthNoteProvider(HealthNoteRepository(database));
    calculations = CalculationProvider(CalculationRepository(database));
    favorites = FavoritesProvider(database);
    backup = BackupService(database, settings, documentsDir ?? getApplicationDocumentsDirectory);
  }

  final AppDatabase database;
  final NotificationService notifications;
  final SettingsProvider settings;
  final AppLock lock;
  final share = ShareService();

  /// The area where tools open: the whole screen, or one side when unfolded.
  final detailNavigator = GlobalKey<NavigatorState>();

  /// A tapped notification that arrived before the screen was ready.
  String? pendingTool;
  late final ReminderScheduler scheduler;
  late final NoteProvider notes;
  late final ShoppingProvider shopping;
  late final TodoProvider todos;
  late final BirthdayProvider birthdays;
  late final MedicineProvider medicines;
  late final TransactionProvider transactions;
  late final BankAccountProvider accounts;
  late final PaymentProvider payments;
  late final DetectionProvider detection;
  late final BudgetProvider budgets;
  late final SavingsProvider savings;
  late final LoanProvider loans;
  late final HealthProfileProvider profile;
  late final WaterProvider water;
  late final WalkingProvider walking;
  late final AssistantProvider assistant;
  late final WeatherProvider weather;
  late final WeightProvider weights;
  late final HealthNoteProvider healthNotes;
  late final CalculationProvider calculations;
  late final FavoritesProvider favorites;
  late final BackupService backup;

  List<LoadableProvider> get _all => [
    notes,
    shopping,
    todos,
    birthdays,
    medicines,
    transactions,
    accounts,
    payments,
    detection,
    budgets,
    savings,
    loans,
    profile,
    water,
    walking,
    weights,
    healthNotes,
    calculations,
    favorites,
  ];

  Future<void> loadAll() async {
    await Future.wait([for (final p in _all) p.load()]);
    await accounts.forgetUnused();
  }

  /// "I drank it" or "I took it" was pressed on a reminder with [what] to log.
  Future<void> reminderDone(String toolId, String what) async {
    if (toolId == 'water') {
      final ml = int.tryParse(what);
      if (ml != null) await water.add(ml);
    } else if (toolId == 'medicine') {
      final [id, at, ...] = [...what.split('@'), ''];
      final medicine = medicines.byId(int.tryParse(id) ?? -1), time = DateTime.tryParse(at);
      if (medicine != null && time != null) await medicines.mark(Dose(medicine, time, null), DoseStatus.taken);
    }
  }

  /// After a restore: show the new data and rebuild its reminders.
  Future<void> reloadAfterRestore() async {
    await loadAll();
    await scheduler.refresh();
    await walking.start();
  }

  List<SingleChildWidget> get providers => [
    Provider.value(value: this),
    Provider.value(value: notifications),
    Provider.value(value: scheduler),
    Provider.value(value: share),
    Provider.value(value: backup),
    ChangeNotifierProvider.value(value: settings),
    ChangeNotifierProvider.value(value: notes),
    ChangeNotifierProvider.value(value: shopping),
    ChangeNotifierProvider.value(value: todos),
    ChangeNotifierProvider.value(value: birthdays),
    ChangeNotifierProvider.value(value: medicines),
    ChangeNotifierProvider.value(value: transactions),
    ChangeNotifierProvider.value(value: lock),
    ChangeNotifierProvider.value(value: accounts),
    ChangeNotifierProvider.value(value: payments),
    ChangeNotifierProvider.value(value: detection),
    ChangeNotifierProvider.value(value: budgets),
    ChangeNotifierProvider.value(value: savings),
    ChangeNotifierProvider.value(value: loans),
    ChangeNotifierProvider.value(value: profile),
    ChangeNotifierProvider.value(value: water),
    ChangeNotifierProvider.value(value: walking),
    ChangeNotifierProvider.value(value: assistant),
    ChangeNotifierProvider.value(value: weather),
    ChangeNotifierProvider.value(value: weights),
    ChangeNotifierProvider.value(value: healthNotes),
    ChangeNotifierProvider.value(value: calculations),
    ChangeNotifierProvider.value(value: favorites),
  ];
}
