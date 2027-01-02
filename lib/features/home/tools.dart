import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/l10n.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/motion.dart';
import '../../core/theme/worlds.dart';
import '../../core/widgets/adaptive.dart';
import '../../shared/providers/settings_provider.dart';
import '../accounts/accounts_screen.dart';
import '../accounts/bank_account_provider.dart';
import '../assistant/screens/assistant_screen.dart';
import '../birthdays/birthday_provider.dart';
import '../birthdays/birthdays_screen.dart';
import '../bmi/bmi_screen.dart';
import '../budgets/budget_provider.dart';
import '../budgets/budgets_screen.dart';
import '../calculators/calculation_provider.dart';
import '../calculators/calculator_screen.dart';
import '../calculators/calculator_specs.dart';
import '../detection/detection_provider.dart';
import '../detection/detection_screen.dart';
import '../expenses/expenses_screen.dart';
import '../expenses/transaction_provider.dart';
import '../health/health_profile_provider.dart';
import '../health_notes/health_note_provider.dart';
import '../health_notes/health_notes_screen.dart';
import '../loans/loan_provider.dart';
import '../loans/loans_screen.dart';
import '../medicine/medicine_provider.dart';
import '../medicine/medicine_screen.dart';
import '../notes/note_provider.dart';
import '../notes/notes_screen.dart';
import '../payments/due_payment.dart';
import '../payments/payment_provider.dart';
import '../payments/payments_screen.dart';
import '../reports/reports_screen.dart';
import '../savings/savings_provider.dart';
import '../savings/savings_screen.dart';
import '../shopping/shopping_provider.dart';
import '../shopping/shopping_screen.dart';
import '../tracker/tracked_payment.dart';
import '../tracker/tracker_screen.dart';
import '../todo/todo_provider.dart';
import '../todo/todo_screen.dart';
import '../walking/walking_provider.dart';
import '../walking/walking_screen.dart';
import '../water/water_provider.dart';
import '../water/water_screen.dart';
import '../weather/weather_screen.dart';
import '../weight/weight_provider.dart';
import '../weight/weight_screen.dart';

enum ToolGroup {
  daily('Daily Life', World.daily),
  money('Money', World.money),
  health('Health', World.health),
  calculators('Smart Calculators', World.calc);

  const ToolGroup(this.title, this.world);
  final String title;
  final World world;
}

class AppTool {
  const AppTool(this.id, this.title, this.group, this._screen, {this.keywords = ''});
  final String id, title, keywords;
  final ToolGroup group;

  /// Label under a small icon.
  String get short => _short[id] ?? title;
  final WidgetBuilder _screen;

  /// The screen, dressed in its category's look.
  WidgetBuilder get build =>
      (_) => WorldTheme(
        world: group.world,
        child: Builder(builder: _screen),
      );

  bool matches(String query) {
    final q = query.trim().toLowerCase();
    return title.toLowerCase().contains(q) || keywords.contains(q);
  }
}

const _short = {
  'notes': 'Notes',
  'shopping': 'Shopping',
  'todo': 'To-do',
  'birthdays': 'Birthdays',
  'medicine': 'Medicine',
  'expenses': 'Expenses',
  'accounts': 'Banks',
  'messages': 'Bank SMS',
  'tracker': 'Tracker',
  'payments': 'Due Dates',
  'budgets': 'Budget',
  'savings': 'Savings',
  'loans': 'Loans',
  'reports': 'Reports',
  'bmi': 'BMI',
  'water': 'Water',
  'walking': 'Walking',
  'weight': 'Weight',
  'health_notes': 'Health Notes',
  'hospitals': 'Hospitals',
  'weather': 'Weather',
  'emi': 'EMI',
  'gst': 'GST',
  'age': 'Age',
  'percentage': 'Percentage',
  'discount': 'Discount',
  'interest': 'Interest',
  'date_difference': 'Dates',
};

final List<AppTool> appTools = [
  AppTool('notes', 'Personal Notes', ToolGroup.daily, (_) => const NotesScreen(), keywords: 'memo write diary'),
  AppTool('shopping', 'Shopping List', ToolGroup.daily, (_) => const ShoppingScreen(), keywords: 'grocery buy items'),
  AppTool('todo', 'To-do List', ToolGroup.daily, (_) => const TodoScreen(), keywords: 'task work reminder'),
  AppTool('birthdays', 'Birthday Reminders', ToolGroup.daily, (_) => const BirthdaysScreen(), keywords: 'bday date'),
  AppTool('medicine', 'Medicine Reminders', ToolGroup.daily, (_) => const MedicineScreen(), keywords: 'tablet pill dose'),
  AppTool('expenses', 'Income & Expenses', ToolGroup.money, (_) => const ExpensesScreen(), keywords: 'money transaction spend cash upi'),
  AppTool('accounts', 'Bank Accounts', ToolGroup.money, (_) => const AccountsScreen(), keywords: 'balance savings account atm'),
  AppTool('tracker', 'Payment Tracker', ToolGroup.money, (_) => const TrackerScreen(), keywords: 'phonepe google pay gpay paytm upi bhim automatic refund failed income expense'),
  AppTool('messages', 'Bank Messages', ToolGroup.money, (_) => const DetectionScreen(), keywords: 'sms automatic detect notification'),
  AppTool('payments', 'Due Dates & Payments', ToolGroup.money, (_) => const PaymentsScreen(), keywords: 'bill emi rent reminder upcoming overdue calendar'),
  AppTool('budgets', 'Monthly Budget', ToolGroup.money, (_) => const BudgetsScreen(), keywords: 'limit spending'),
  AppTool('savings', 'Savings Tracker', ToolGroup.money, (_) => const SavingsScreen(), keywords: 'goal target'),
  AppTool('loans', 'Loan Details', ToolGroup.money, (_) => const LoansScreen(), keywords: 'emi bank debt'),
  AppTool('reports', 'Monthly Reports', ToolGroup.money, (_) => const ReportsScreen(), keywords: 'pdf chart summary'),
  AppTool('hospitals', 'Hospital Finder', ToolGroup.health, (_) => const AssistantScreen(), keywords: 'doctor clinic pain fever emergency ambulance government nearby near me aspatri'),
  AppTool('weather', 'Weather', ToolGroup.health, (_) => const WeatherScreen(), keywords: 'rain sun heat hot cold temperature forecast climate elders children vathavaranam mausam'),
  AppTool('bmi', 'BMI Calculator', ToolGroup.health, (_) => const BmiScreen(), keywords: 'body mass index height'),
  AppTool('water', 'Water Intake', ToolGroup.health, (_) => const WaterScreen(), keywords: 'drink glass'),
  AppTool('walking', 'Walking Counter', ToolGroup.health, (_) => const WalkingScreen(), keywords: 'steps pedometer distance'),
  AppTool('weight', 'Weight Tracker', ToolGroup.health, (_) => const WeightScreen(), keywords: 'kg'),
  AppTool('health_notes', 'Health Notes', ToolGroup.health, (_) => const HealthNotesScreen(), keywords: 'symptoms doctor'),
  AppTool('emi', 'EMI Calculator', ToolGroup.calculators, (_) => CalculatorScreen(spec: emiSpec), keywords: 'loan monthly'),
  AppTool('gst', 'GST Calculator', ToolGroup.calculators, (_) => CalculatorScreen(spec: gstSpec), keywords: 'tax cgst sgst igst'),
  AppTool('age', 'Age Calculator', ToolGroup.calculators, (_) => CalculatorScreen(spec: ageSpec), keywords: 'birth years'),
  AppTool('percentage', 'Percentage Calculator', ToolGroup.calculators, (_) => CalculatorScreen(spec: percentageSpec), keywords: 'percent marks'),
  AppTool('discount', 'Discount Calculator', ToolGroup.calculators, (_) => CalculatorScreen(spec: discountSpec), keywords: 'offer sale price'),
  AppTool('interest', 'Interest Calculator', ToolGroup.calculators, (_) => CalculatorScreen(spec: interestSpec), keywords: 'simple compound vaddi'),
  AppTool('date_difference', 'Date Difference', ToolGroup.calculators, (_) => CalculatorScreen(spec: dateDifferenceSpec), keywords: 'days between'),
];

AppTool? toolById(String id) => appTools.where((t) => t.id == id).firstOrNull;

/// Opens a tool from the card owning [context] and records it as recent.
Future<void> openTool(BuildContext context, AppTool tool, {bool reveal = true}) {
  final settings = context.read<SettingsProvider>();
  final origin = reveal ? RevealRoute.originOf(context) : null;
  final done = openPage(context, tool.build, origin: origin);
  settings.addRecent(tool.id);
  return done;
}

/// One live line under a tool's name, or null when there is nothing to say.
String? toolStatus(BuildContext context, String id) {
  final now = DateTime.now();
  final cur = context.select((SettingsProvider s) => s.currency);
  switch (id) {
    case 'notes':
      return context.t('{n} notes', {'n': context.watch<NoteProvider>().items.length});
    case 'shopping':
      return context.t('{n} to buy', {'n': context.watch<ShoppingProvider>().active.where((i) => !i.purchased).length});
    case 'todo':
      return context.t('{n} pending', {'n': context.watch<TodoProvider>().pending.length});
    case 'birthdays':
      final next = context.watch<BirthdayProvider>().upcoming(now).firstOrNull;
      return next == null ? null : '${next.name} · ${daysLeftText(context, next.daysLeft(now))}';
    case 'medicine':
      final left = context.watch<MedicineProvider>().dosesOn(now).where((d) => d.log == null).length;
      return left == 0 ? null : context.t('{n} doses left today', {'n': left});
    case 'expenses':
      return context.t('{amount} spent', {'amount': cur.minor(context.watch<TransactionProvider>().summary(now).expense, compact: true)});
    case 'accounts':
      final n = context.watch<BankAccountProvider>().items.length;
      return n == 0 ? null : context.t(n == 1 ? '1 account' : '{n} accounts', {'n': n});
    case 'messages':
      final p = context.watch<DetectionProvider>();
      return p.review.isNotEmpty ? context.t('{n} to review', {'n': p.review.length}) : context.t(p.status.working ? 'Detecting automatically' : 'Automatic detection is off');
    case 'tracker':
      final n = trackedIn(context.watch<TransactionProvider>().inMonth(now)).length;
      return n == 0 ? null : context.t(n == 1 ? '1 payment this month' : '{n} payments this month', {'n': n});
    case 'payments':
      final p = context.watch<PaymentProvider>();
      final late = p.inState(now, {DueState.overdue}).length;
      if (late > 0) return context.t('{n} overdue', {'n': late});
      return p.pending.isEmpty ? null : dueText(context, p.pending.first.dueDate, now);
    case 'budgets':
      final p = context.watch<BudgetProvider>();
      context.watch<TransactionProvider>();
      final total = p.inMonth(now).where((b) => b.isTotal).firstOrNull;
      return total == null ? null : context.t('{n}% used', {'n': (p.spent(total) * 100 / total.amount).round()});
    case 'savings':
      final p = context.watch<SavingsProvider>();
      return p.items.isEmpty ? null : context.t('{amount} saved', {'amount': cur.minor(p.totalSaved, compact: true)});
    case 'loans':
      final p = context.watch<LoanProvider>();
      return p.items.isEmpty ? null : context.t('{amount} left', {'amount': cur.minor(p.totalRemaining, compact: true)});
    case 'bmi':
      final last = context.watch<CalculationProvider>().of('bmi').firstOrNull;
      return last == null ? null : '${last.result['BMI']}';
    case 'water':
      return '${context.watch<WaterProvider>().totalOn(now)} / ${context.watch<HealthProfileProvider>().profile.waterGoalMl} ml';
    case 'walking':
      final p = context.watch<WalkingProvider>(), steps = p.stepsOn(now);
      if (steps == 0 && p.status == StepStatus.needsPermission) return context.t('Open to allow counting');
      return context.t('{n} steps', {'n': steps});
    case 'weight':
      final w = context.watch<WeightProvider>().latest;
      return w == null ? null : '${trimNum(w.kg, 1)} kg';
    case 'health_notes':
      final n = context.watch<HealthNoteProvider>().items.length;
      return n == 0 ? null : context.t('{n} notes', {'n': n});
  }
  return null;
}
