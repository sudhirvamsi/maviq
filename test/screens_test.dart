import 'dart:io';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:maviq/app.dart';
import 'package:maviq/core/widgets/glass.dart';
import 'package:maviq/features/assistant/widgets/finder_scene.dart';
import 'package:maviq/features/splash/splash_screen.dart';
import 'package:maviq/core/l10n/l10n.dart';
import 'package:maviq/core/utils/dates.dart';
import 'package:maviq/features/accounts/accounts_screen.dart';
import 'package:maviq/features/accounts/bank_account.dart';
import 'package:maviq/features/birthdays/birthday.dart';
import 'package:maviq/features/budgets/budget.dart';
import 'package:maviq/features/detection/detection_repository.dart';
import 'package:maviq/features/detection/detection_screen.dart';
import 'package:maviq/features/detection/inbox.dart';
import 'package:maviq/features/expenses/money_transaction.dart';
import 'package:maviq/features/health_notes/health_note.dart';
import 'package:maviq/features/home/home_page.dart';
import 'package:maviq/features/home/tool_widgets.dart';
import 'package:maviq/features/home/tools.dart';
import 'package:maviq/features/loans/loan.dart';
import 'package:maviq/features/loans/loans_screen.dart';
import 'package:maviq/features/lock/app_lock_screen.dart';
import 'package:maviq/features/medicine/medicine.dart';
import 'package:maviq/features/notes/note.dart';
import 'package:maviq/features/payments/due_payment.dart';
import 'package:maviq/features/savings/savings_goal.dart';
import 'package:maviq/features/savings/savings_screen.dart';
import 'package:maviq/features/settings/about_screens.dart';
import 'package:maviq/features/settings/backup_screen.dart';
import 'package:maviq/features/settings/notification_settings_screen.dart';
import 'package:maviq/features/shopping/shopping_item.dart';
import 'package:maviq/features/todo/todo_task.dart';
import 'package:maviq/features/tracker/payment_details_screen.dart';
import 'package:maviq/features/tracker/payment_list_screen.dart';
import 'package:maviq/features/tracker/tracked_payment.dart';
import 'package:maviq/features/walking/step_repository.dart';
import 'package:maviq/features/walking/walk_report_screen.dart';
import 'package:maviq/features/walking/walk_screen.dart';
import 'package:maviq/features/weight/weight_log.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

/// Blank map squares instead of downloads.
class _NoTiles extends TileProvider {
  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) => MemoryImage(TileProvider.transparentImage);
}

Future<void> seed(TestEnv env) async {
  final s = env.services, now = DateTime.now(), today = dateOnly(now);
  await s.notes.save(Note(title: 'A fairly long note title that must not overflow', body: 'Body ' * 30, category: 'Family', pinned: true, createdAt: now, updatedAt: now));
  await s.shopping.save(ShoppingItem(name: 'Basmati rice premium quality', quantity: 25, unit: 'kg', price: 1234567, createdAt: now));
  await s.todos.save(TodoTask(title: 'Pay the electricity bill', details: 'Before noon', dueAt: now.add(const Duration(hours: 3)), remind: true, priority: Priority.high, createdAt: now));
  await s.birthdays.save(Birthday(name: 'Venkata Lakshmi Narasimha', date: DateTime(1990, now.month, now.day)));
  await s.medicines.save(Medicine(name: 'Paracetamol', dosage: '1 tablet after food', times: const [480, 840, 1260], start: today));
  await s.medicines.mark(s.medicines.dosesOn(today).first, DoseStatus.taken);
  await s.accounts.save(BankAccount(bank: 'State Bank of India', lastDigits: '1234', balance: 123456789000, balanceAt: now, fromBank: true, createdAt: now));
  await s.accounts.save(BankAccount(bank: 'A Rather Long Cooperative Bank Name', balance: -5000, balanceAt: now, createdAt: now));
  await s.accounts.save(BankAccount(bank: 'HDFC', createdAt: now));
  for (final text in const ['Your account XX1234 is debited with Rs. 5,000.', 'Available balance is Rs. 75,000.', 'EMI of Rs 3,150 for loan with Bajaj Finserv is due on 05/01/2027']) {
    await s.detection.paste(text);
  }
  for (final (i, text) in const [
    'RAVI KUMAR\nhas sent ₹500 to your bank account',
    'Paid ₹12,34,567.50 to A Rather Long Merchant Name Private Ltd',
    'Refund of ₹250 from AMAZON has been credited',
    'Payment failed\nPayment of ₹900 to SITA DEVI failed',
  ].indexed) {
    await DetectionRepository(s.database).process(
      IncomingMessage(
        text: text,
        time: now.subtract(Duration(seconds: i)),
        origin: MessageOrigin.app,
        app: 'com.phonepe.app',
      ),
    );
  }
  await s.loadAll();
  env.inbox.now = InboxStatus(allowed: true, on: true, connected: false, smsApp: 'Messages', seen: now, hidden: now);
  await s.detection.configure(on: true);
  for (final (income, amount, category) in const [(true, 1234567890, 'Salary'), (false, 98765432, 'Entertainment'), (false, 5000, 'Food')]) {
    await s.transactions.save(MoneyTransaction(isIncome: income, amount: amount, category: category, method: 'Bank transfer', date: today, createdAt: now));
  }
  for (final (title, days, repeat) in const [
    ('Electricity bill', -4, PaymentRepeat.monthly),
    ('House rent', 0, PaymentRepeat.monthly),
    ('Health insurance premium', 5, PaymentRepeat.yearly),
    ('School fees', 40, PaymentRepeat.quarterly),
  ]) {
    await s.payments.save(DuePayment(title: title, description: 'Pay online', category: 'Electricity', amount: 1234500, dueDate: addDays(today, days), repeat: repeat, createdAt: now));
  }
  await s.payments.markPaid(s.payments.items.last, amount: 1234500, paidOn: today);
  await s.budgets.save(Budget(month: monthKey(now), amount: 100000000));
  final goal = await s.savings.save(SavingsGoal(name: 'New motorcycle', target: 15000000, targetDate: DateTime(now.year + 1, 1, 1), createdAt: now));
  await s.savings.contribute(Contribution(goalId: goal, amount: 5000000, date: today));
  final loan = await s.loans.save(Loan(name: 'Home loan', lender: 'State Bank', principal: 250000000, rate: 8.5, months: 240, emi: 2169558, start: DateTime(now.year - 1, now.month)));
  await s.loans.pay(LoanPayment(loanId: loan, amount: 2169558, date: today));
  await s.water.add(1500);
  await s.weights.save(WeightLog(date: addDays(today, -3), kg: 72));
  await s.weights.save(WeightLog(date: today, kg: 71.4));
  await s.healthNotes.save(HealthNote(date: today, title: 'Fever', symptoms: 'Headache', observations: 'Better by evening', severity: 2));
  await s.walking.addManual(today, 4321);
  await s.favorites.toggle('emi');
  await s.settings.addRecent('gst');
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting();
    // The real font, so that overflow checks mean something.
    final font = FontLoader('PlusJakartaSans')..addFont(File('assets/fonts/PlusJakartaSans.ttf').readAsBytes().then(ByteData.sublistView));
    await font.load();
    await (FontLoader('LexendExa')..addFont(File('assets/fonts/LexendExa.ttf').readAsBytes().then(ByteData.sublistView))).load();
  });

  Future<TestEnv> start(WidgetTester tester, {Size size = const Size(400, 850), double text = 1, bool data = true, FakeSteps? steps, FakePlaces? places}) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    tester.platformDispatcher
      ..accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true)
      ..textScaleFactorTestValue = text;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    final env = (await tester.runAsync(() async {
      final e = await createEnv(noIsolate: true, steps: steps, places: places);
      if (data) await seed(e);
      return e;
    }))!;
    addTearDown(env.close);
    await tester.pumpWidget(MaviqApp(services: env.services, showSplash: false));
    await tester.pump(const Duration(seconds: 1));
    return env;
  }

  /// Lets real database work finish, then draws the outcome.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 15)));
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  /// Scrolls the list on the left until the tool can be tapped.
  Future<void> findTool(WidgetTester tester, String name) async {
    for (var i = 0; i < 40 && find.text(name).hitTestable().evaluate().isEmpty; i++) {
      await tester.dragFrom(const Offset(250, 400), Offset(0, i < 20 ? -150 : 150));
      await tester.pump(const Duration(seconds: 1));
    }
  }

  /// Scrolls to the end so that every lazily built row is laid out.
  Future<void> scrollThrough(WidgetTester tester) async {
    final lists = find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down).hitTestable();
    if (lists.evaluate().isEmpty) return;
    for (var i = 0; i < 12; i++) {
      await tester.drag(lists.first, const Offset(0, -500), warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pump(const Duration(seconds: 1));
  }

  for (final (name, size, text, data) in [
    ('phone', const Size(400, 850), 1.0, true),
    ('small phone, large text', const Size(320, 600), 1.5, true),
    ('unfolded phone', const Size(673, 841), 1.0, true),
    ('empty app, tablet', const Size(1000, 800), 1.0, false),
  ]) {
    testWidgets('every screen lays out: $name', (tester) async {
      final env = await start(tester, size: size, text: text, data: data);
      final broken = <String>[];
      void check(String where) {
        for (Object? e; (e = tester.takeException()) != null;) {
          broken.add('$where: ${e.toString().split('\n').first}');
        }
      }

      for (var tab = 0; tab < 5; tab++) {
        await tester.tap(find.byKey(ValueKey('tab_${const ['home', 'daily', 'money', 'health', 'settings'][tab]}')).hitTestable().first);
        await tester.pump(const Duration(seconds: 1));
        check('tab $tab');
        await scrollThrough(tester);
        check('tab $tab scrolled');
      }

      final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
      final screens = <String, WidgetBuilder>{
        for (final t in appTools) t.id: t.build,
        'calculators': (_) => const CalculatorsPage(),
        'search': (_) => const SearchScreen(),
        'notification settings': (_) => const NotificationSettingsScreen(),
        'app lock': (_) => const AppLockScreen(),
        'backup': (_) => const BackupScreen(),
        'privacy': (_) => const PrivacyScreen(),
        'about': (_) => const AboutScreen(),
        'payment list': (_) => PaymentListScreen(month: DateTime.now()),
        'payment apps': (_) => const PaymentAppsScreen(),
        if (data) 'payment': (_) => PaymentDetailsScreen(payment: trackedIn(env.services.transactions.items).first),
        if (data) 'failed payment': (_) => PaymentDetailsScreen(payment: TrackedPayment.failed(env.services.detection.failed.single)),
        if (data) 'account': (_) => AccountScreen(accountId: env.services.accounts.items.first.id!),
        if (data) 'goal': (_) => GoalScreen(goalId: env.services.savings.items.first.id!),
        if (data) 'loan': (_) => LoanScreen(loanId: env.services.loans.items.first.id!),
      };
      for (final e in screens.entries) {
        nav.push(MaterialPageRoute<void>(builder: e.value));
        await settle(tester);
        check(e.key);
        for (var i = 1; i < find.byType(Tab).evaluate().length; i++) {
          await tester.tap(find.byType(Tab).at(i));
          await tester.pump(const Duration(seconds: 1));
          await tester.pump(const Duration(seconds: 1));
          check('${e.key} tab $i');
        }
        await scrollThrough(tester);
        check('${e.key} scrolled');
        final fab = find.byType(FloatingActionButton).hitTestable();
        if (fab.evaluate().isNotEmpty) {
          await tester.tap(fab.first);
          await tester.pump(const Duration(seconds: 1));
          await tester.pump(const Duration(seconds: 1));
          check('${e.key} form');
          nav.pop();
          await tester.pump(const Duration(seconds: 1));
        }
        nav.popUntil((r) => r.isFirst);
        await tester.pump(const Duration(seconds: 1));
        await tester.pump(const Duration(seconds: 1));
      }
      expect(broken, isEmpty);
    });
  }

  testWidgets('add, find and delete a note through the UI', (tester) async {
    final env = await start(tester, data: false);
    await tester.tap(find.text('Daily Life').hitTestable().last);
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('Personal Notes').hitTestable());
    await settle(tester);
    await tester.tap(find.text('Add note'));
    await settle(tester);
    await tester.tap(find.text('Save'));
    await tester.pump();
    expect(find.text('This field is required'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).first, 'Gas booking');
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(env.services.notes.items.single.title, 'Gas booking');
    expect(find.text('Gas booking').hitTestable(), findsOneWidget);
    await tester.tap(find.byIcon(Icons.more_vert_rounded));
    await settle(tester);
    await tester.tap(find.text('Delete'));
    await settle(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await settle(tester);
    expect(env.services.notes.items, isEmpty);
  });

  testWidgets('add an expense from Home', (tester) async {
    final env = await start(tester, data: false);
    await tester.tap(find.text('Add expense'));
    await settle(tester);
    await tester.enterText(find.byType(TextFormField).first, '250.50');
    await tester.ensureVisible(find.widgetWithText(FilledButton, 'Save'));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await settle(tester);
    final t = env.services.transactions.items.single;
    expect((t.amount, t.isIncome, t.category), (25050, false, 'Food'));
    expect(find.textContaining('₹250.50'), findsWidgets);
  });

  testWidgets('a card is added with its company found, and its numbers need the owner', (tester) async {
    final env = await start(tester, data: false);
    Future<void> press(Finder f) async {
      await tester.ensureVisible(f);
      await tester.pump();
      await tester.tap(f);
      await settle(tester);
    }

    openToolFromNotification(env.services, 'accounts');
    await settle(tester);
    await press(find.text('Add bank'));
    for (final (i, v) in const ['SBI', '123456789012', '500', '4111111111111112', '0828', '737'].indexed) {
      await tester.enterText(find.byType(TextFormField).at(i), v);
    }
    await tester.pump();
    expect(find.text('VISA'), findsOneWidget);
    final save = find.widgetWithText(FilledButton, 'Save');
    await press(save);
    expect(env.services.accounts.items, isEmpty, reason: 'the card number has a typing mistake');
    await tester.enterText(find.byType(TextFormField).at(3), '4111111111111111');
    env.device.screenLock = false;
    await press(save);
    expect(env.services.accounts.items, isEmpty, reason: 'the phone has no screen lock');
    env.device.screenLock = true;
    await press(save);
    expect(env.services.accounts.items.single.lastDigits, '9012');
    expect(find.textContaining('1111'), findsOneWidget);
    expect(find.textContaining('737'), findsNothing);

    await press(find.text('SBI'));
    await press(find.text('Show'));
    expect(find.text('737'), findsNothing, reason: 'the owner did not confirm');
    env.device.answer = true;
    await press(find.text('Show'));
    for (final v in ['123456789012', '4111 1111 1111 1111', '08/28', '737']) {
      expect(find.text(v), findsOneWidget);
    }
    await tester.pump(const Duration(seconds: 31));
    expect(find.text('737'), findsNothing, reason: 'hidden again by itself');
  });

  testWidgets('each bank shows its own balance, and an expense asks for its bank', (tester) async {
    final env = await start(tester, data: false);
    final now = DateTime.now();
    await tester.runAsync(() async {
      await env.services.accounts.save(BankAccount(bank: 'SBI', lastDigits: '1234', balance: 1000000, balanceAt: now, createdAt: now));
      await env.services.accounts.save(BankAccount(bank: 'HDFC', balance: 500000, balanceAt: now, createdAt: now));
    });
    await settle(tester);
    expect(find.text('₹10,000'), findsOneWidget);
    expect(find.text('₹5,000'), findsOneWidget);

    await tester.tap(find.text('Add expense'));
    await settle(tester);
    await tester.enterText(find.byType(TextFormField).first, '750');
    expect(find.text('Bank account'), findsNothing, reason: 'cash does not touch a bank');
    Future<void> press(Finder f) async {
      await tester.ensureVisible(f);
      await tester.pump();
      await tester.tap(f);
      await settle(tester);
    }

    await press(find.widgetWithText(ChoiceChip, 'UPI'));
    await press(find.widgetWithText(FilledButton, 'Save'));
    expect(env.services.transactions.items, isEmpty, reason: 'the bank must be chosen first');
    await press(find.widgetWithText(ChoiceChip, 'HDFC'));
    await press(find.widgetWithText(FilledButton, 'Save'));
    expect(find.text('₹5,000'), findsOneWidget, reason: 'a balance is never worked out from entries');
    expect(find.textContaining('1 transaction after this'), findsOneWidget);
  });

  testWidgets('payment tracker: totals, filters, search and the message of a payment', (tester) async {
    final env = await start(tester, data: false);
    Future<Outcome> add(String text, String app) => DetectionRepository(env.services.database).process(IncomingMessage(text: text, time: DateTime.now(), origin: MessageOrigin.app, app: app));
    await tester.runAsync(() async {
      await add('RAVI KUMAR\nhas sent ₹500 to your bank account', 'com.phonepe.app');
      await add('Paid ₹120 to SITA', 'net.one97.paytm');
      await add('Payment failed\nPayment of ₹900 to GITA failed', 'com.phonepe.app');
      await env.services.loadAll();
    });
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first)..push(MaterialPageRoute<void>(builder: toolById('tracker')!.build));
    await settle(tester);
    expect(find.text('₹380'), findsOneWidget, reason: '500 in, 120 out, the failed 900 not counted');
    nav.push(MaterialPageRoute<void>(builder: (_) => PaymentListScreen(month: DateTime.now())));
    await settle(tester);
    expect(find.text('+₹500').hitTestable(), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Paytm'));
    await settle(tester);
    expect(find.text('+₹500').hitTestable(), findsNothing);
    expect(find.text('−₹120').hitTestable(), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, 'All apps'));
    await tester.enterText(find.byType(TextField), 'ravi');
    await settle(tester);
    expect(find.text('−₹120').hitTestable(), findsNothing);
    await tester.tap(find.text('+₹500').hitTestable());
    await settle(tester);
    expect(find.textContaining('has sent ₹500 to your bank account'), findsOneWidget);
    expect(find.text('PhonePe'), findsWidgets);
  });

  testWidgets('on iOS the tracker explains itself and touches nothing', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    try {
      await start(tester, data: false);
      for (final id in ['tracker', 'messages']) {
        tester.state<NavigatorState>(find.byType(Navigator).first).push(MaterialPageRoute<void>(builder: toolById(id)!.build));
        await settle(tester);
        expect(find.text('Not available on this device').hitTestable(), findsOneWidget);
      }
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('detection asks for consent first, and a pasted message is added after review', (tester) async {
    final env = await start(tester, data: false);
    tester.state<NavigatorState>(find.byType(Navigator).first).push(MaterialPageRoute<void>(builder: toolById('messages')!.build));
    await settle(tester);
    await tester.tap(find.text('Turn on'));
    await settle(tester);
    expect(env.inbox.now.on, isFalse);
    await tester.tap(find.text('Not now'));
    await settle(tester);
    expect((env.inbox.now.on, env.inbox.opened), (false, 0));
    await tester.tap(find.text('Turn on'));
    await settle(tester);
    await tester.tap(find.text('I agree'));
    await settle(tester);
    expect((env.inbox.now.on, env.inbox.now.apps, env.inbox.opened), (true, true, 1));

    await tester.ensureVisible(find.text('Paste a bank message'));
    await tester.tap(find.text('Paste a bank message'));
    await settle(tester);
    await tester.enterText(find.byType(TextFormField), 'HDFC Bank: Rs 640 debited from A/c XX5678 to MEDPLUS. Avl Bal Rs 9,360.00');
    await tester.tap(find.text('Read it'));
    await settle(tester);
    expect(env.services.transactions.items, isEmpty);
    await tester.ensureVisible(find.widgetWithText(FilledButton, 'Add'));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Add'));
    await settle(tester);
    await tester.tap(find.text('Add account'));
    await settle(tester);
    await tester.ensureVisible(find.widgetWithText(FilledButton, 'Save'));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await settle(tester);
    await settle(tester);
    final t = env.services.transactions.items.single, a = env.services.accounts.items.single;
    expect((t.amount, t.category, t.detected, t.accountId), (64000, 'Health', true, a.id));
    expect((a.label, a.balance, a.fromBank), ('HDFC Bank ··5678', 936000, true));
    expect(env.services.detection.review, isEmpty);
  });

  testWidgets('GST calculator shows, clears and stores its result', (tester) async {
    final env = await start(tester, data: false);
    tester.state<NavigatorState>(find.byType(Navigator).first).push(MaterialPageRoute<void>(builder: toolById('gst')!.build));
    await settle(tester);
    await tester.enterText(find.byType(TextFormField).first, '1000');
    await tester.tap(find.text('Calculate'));
    await settle(tester);
    expect(find.text('₹1,180'), findsOneWidget);
    expect(env.services.calculations.of('gst'), hasLength(1));
    await tester.enterText(find.byType(TextFormField).first, '2000');
    await tester.pump();
    expect(find.text('₹1,180'), findsNothing, reason: 'old result must not sit beside new input');
  });

  testWidgets('splash shows the name, then opens Home; a tap skips it', (tester) async {
    tester.view
      ..physicalSize = const Size(400, 850)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    late TestEnv env;
    await tester.runAsync(() async => env = await createEnv(noIsolate: true));
    addTearDown(env.close);
    await tester.pumpWidget(MaviqApp(services: env.services));
    await tester.pump(const Duration(milliseconds: 1500));
    expect(find.text('MAVIQ'), findsOneWidget);
    expect(find.text('Make Life Smarter'), findsOneWidget);
    expect(find.text('Add expense'), findsNothing);
    await tester.tapAt(const Offset(200, 300));
    await tester.pumpAndSettle();
    expect(find.text('Add expense'), findsOneWidget);
    expect(find.byType(SplashGate), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the hospital story plays, rests, and stands still without animations', (tester) async {
    Widget scene({bool off = false}) => MediaQuery(
      data: MediaQueryData(disableAnimations: off),
      child: const Directionality(
        textDirection: TextDirection.ltr,
        child: Center(child: FinderScene()),
      ),
    );
    await tester.pumpWidget(scene());
    for (var i = 0; i < 80; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull, reason: '$i');
    }
    expect(tester.hasRunningAnimations, isTrue);
    await tester.pump(const Duration(seconds: 2));
    await tester.pump();
    expect(tester.hasRunningAnimations, isFalse, reason: 'rests');
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.hasRunningAnimations, isTrue, reason: 'starts again');
    await tester.pumpWidget(scene(off: true));
    await tester.pump();
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('the top of Home stays while the rest scrolls', (tester) async {
    await start(tester, size: const Size(360, 700), data: false);
    final search = tester.getTopLeft(find.byTooltip('Search all tools')), balance = tester.getTopLeft(find.text('Balance this month'));
    await tester.drag(find.text('Balance this month'), const Offset(0, -60));
    await settle(tester);
    expect(tester.getTopLeft(find.byTooltip('Search all tools')), search);
    expect(tester.getTopLeft(find.text('Balance this month')).dy, lessThan(balance.dy));
    double glass() => tester.widget<TopGlass>(find.byType(TopGlass)).scrolled.value;
    expect(glass(), 1, reason: 'matte glass over what scrolls beneath');
    await tester.drag(find.text('Hospital Finder'), const Offset(0, 300));
    await settle(tester);
    expect(glass(), 0);
  });

  testWidgets('the balance on Home shows how much of the income is spent', (tester) async {
    await start(tester, size: const Size(320, 800), text: 1.5, data: false);
    expect(find.text('spent'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    final env = await start(tester, size: const Size(320, 800), text: 1.5, data: false);
    final now = DateTime.now();
    await tester.runAsync(() async {
      for (final (income, amount) in [(true, 100000), (false, 25000)]) {
        await env.services.transactions.save(MoneyTransaction(isIncome: income, amount: amount, category: income ? 'Salary' : 'Food', method: 'Cash', date: DateTime(now.year, now.month, now.day), createdAt: now));
      }
    });
    await settle(tester);
    expect(find.text('25%'), findsOneWidget);
    expect(find.text('spent'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Add expense and Add income share one row on every width', (tester) async {
    for (final (width, text) in [(320.0, 1.5), (360.0, 1.0), (411.0, 1.3)]) {
      await start(tester, size: Size(width, 800), text: text, data: false);
      expect(tester.getCenter(find.text('Add expense')).dy, tester.getCenter(find.text('Add income')).dy, reason: '$width');
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('a walk is started, paused and ended with buttons', (tester) async {
    final steps = FakeSteps()..allowed = true;
    WalkMap.tiles = _NoTiles.new;
    addTearDown(() => WalkMap.tiles = null);
    final env = await start(tester, size: const Size(320, 800), text: 1.5, data: false, steps: steps);
    openToolFromNotification(env.services, 'walking');
    await settle(tester);
    await tester.tap(find.text('Start walk'));
    await settle(tester);
    steps.walk(1500);
    await tester.pump(const Duration(seconds: 3));
    await settle(tester);
    expect(find.text('Walking'), findsOneWidget);
    expect(find.text('1.05 km'), findsWidgets);
    await tester.tap(find.text('Pause'));
    await settle(tester);
    expect(find.text('Paused'), findsOneWidget);
    await tester.tap(find.text('End'));
    await settle(tester);
    await settle(tester); // The end point and its name come a little later.
    expect(find.byType(WalkMap), findsOneWidget);
    expect(find.text('Necklace Road, Hyderabad'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
    Navigator.pop(tester.element(find.byType(WalkMap)));
    await settle(tester);
    expect(find.text('Start walk'), findsOneWidget);
    expect(env.services.walking.walks.single.steps, 1500);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    env.services.walking.dispose();
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('location is explained before it is asked for, and only once', (tester) async {
    final places = FakePlaces()..allowed = false;
    final env = await start(tester, size: const Size(320, 800), text: 1.5, data: false, steps: FakeSteps()..allowed = true, places: places);
    openToolFromNotification(env.services, 'walking');
    await settle(tester);
    await tester.tap(find.text('Start walk'));
    await settle(tester);
    expect(find.text('Show your walks on a map?'), findsOneWidget);
    expect(env.services.walking.walk, isNull);
    await tester.tap(find.text('Cancel'));
    await settle(tester);
    expect(places.asked, 0);
    expect(find.text('Walking'), findsOneWidget, reason: 'the walk starts without a map');
    await tester.tap(find.text('End'));
    await settle(tester);
    await tester.tap(find.text('Start walk'));
    await settle(tester);
    expect(find.text('Show your walks on a map?'), findsNothing);
    expect(env.services.walking.walk, isNotNull);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    env.services.walking.dispose();
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('walking history starts afresh each month, the data stays', (tester) async {
    final env = await start(tester, size: const Size(400, 5000), data: false);
    final now = DateTime.now(), last = DateTime(now.year, now.month, 0);
    await tester.runAsync(() async {
      await env.services.walking.addManual(last, 4567);
      await env.services.walking.addManual(now, 1234);
    });
    tester.state<NavigatorState>(find.byType(Navigator).first).push(MaterialPageRoute<void>(builder: (_) => toolById('walking')!.build(tester.element(find.byType(HomePage)))));
    await settle(tester);
    expect(find.widgetWithText(ListTile, '1234'), findsOneWidget);
    expect(find.widgetWithText(ListTile, '4567'), findsNothing);
    expect(env.services.walking.stepsOn(last), 4567);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a second tap on Taken does not silently forget the dose', (tester) async {
    final env = await start(tester);
    openToolFromNotification(env.services, 'medicine');
    await settle(tester);
    DoseStatus? first() => env.services.medicines.dosesOn(DateTime.now()).first.log?.status;
    final taken = find.widgetWithText(ChoiceChip, 'Taken').first;
    await tester.tap(taken);
    await settle(tester);
    expect(find.text('Already marked as taken'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await settle(tester);
    expect(first(), DoseStatus.taken);
    await tester.tap(taken);
    await settle(tester);
    await tester.tap(find.text('Remove mark'));
    await settle(tester);
    expect(first(), isNull);
    await settle(tester); // Reminders are planned again.
  });

  testWidgets('reaching the water goal is celebrated, also with quick taps', (tester) async {
    final env = await start(tester, data: false);
    final p = env.services.water;
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures();
    openToolFromNotification(env.services, 'water');
    await settle(tester);
    final badge = find.byIcon(Icons.emoji_events_rounded);
    Future<void> add(List<int> amounts) async {
      await tester.runAsync(() => Future.wait([for (final ml in amounts) p.add(ml)]));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump(const Duration(milliseconds: 1000));
    }

    await add([2000]);
    expect(badge, findsNothing);
    expect(find.text('Goal reached!'), findsNothing);
    await add([250, 250, 250]);
    expect(badge, findsOneWidget);
    expect(find.text('2500 ml today. Well done!'), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
    await tester.pump();
    expect(badge, findsNothing);
    expect(find.text('Goal reached!'), findsOneWidget, reason: 'the vessel keeps saying so');
    await tester.tap(find.textContaining('1 glass ('));
    await settle(tester);
    expect(badge, findsNothing);
    expect(find.textContaining('already complete: 3000 of 2500 ml'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('reaching the step goal is celebrated once a day', (tester) async {
    final env = await start(tester, data: false);
    final p = env.services.walking;
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures();
    openToolFromNotification(env.services, 'walking');
    await settle(tester);
    final badge = find.byIcon(Icons.emoji_events_rounded);
    Future<void> add(int steps) async {
      await tester.runAsync(() => p.addManual(DateTime.now(), steps));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump(const Duration(milliseconds: 1000));
    }

    await add(5999);
    expect(badge, findsNothing);
    await add(1);
    expect(badge, findsOneWidget);
    expect(find.text('6000 steps today. Well done!'), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
    await settle(tester); // Lets the day be stored before the database is used again.
    expect(badge, findsNothing);
    await add(100);
    expect(badge, findsNothing);
    expect(await tester.runAsync(StepRepository(env.services.database).goalDay), dateKey(DateTime.now()));
    expect(tester.takeException(), isNull);
  });

  for (final (width, scale) in [(400.0, 1.0), (320.0, 1.5)]) {
    testWidgets('walking report by day, week and month at $width', (tester) async {
      final env = await start(tester, size: Size(width, 850), text: scale, data: false);
      final now = DateTime.now();
      await tester.runAsync(() async {
        for (var i = 0; i < 45; i++) {
          await env.services.walking.addManual(addDays(now, -i), 2500 + (i * 1370) % 5200);
        }
      });
      tester.state<NavigatorState>(find.byType(Navigator).first).push(MaterialPageRoute<void>(builder: (_) => const WalkReportScreen()));
      await settle(tester);
      expect(find.text('Daily average'), findsOneWidget);
      await tester.tap(find.text('Month'));
      await settle(tester);
      expect(find.text(const L10n().month(now)), findsOneWidget);
      expect(tester.widget<IconButton>(find.widgetWithIcon(IconButton, Icons.chevron_right_rounded)).onPressed, isNull, reason: 'no future months');
      await tester.tap(find.byTooltip('Previous month'));
      await settle(tester);
      expect(find.text(const L10n().month(DateTime(now.year, now.month - 1))), findsOneWidget);
      await tester.tap(find.text('Day'));
      await settle(tester);
      expect(find.text('Today'), findsOneWidget);
      expect(find.text('2500'), findsWidgets);
      await tester.tap(find.byTooltip('Previous day'));
      await settle(tester);
      expect(find.text('Yesterday'), findsOneWidget);
      await scrollThrough(tester);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('search finds tools', (tester) async {
    await start(tester, data: false);
    await tester.tap(find.byTooltip('Search all tools'));
    await settle(tester);
    for (final (query, title) in [('emi', 'EMI Calculator'), ('drink', 'Water Intake'), ('steps', 'Walking Counter')]) {
      await tester.enterText(find.byType(TextField).hitTestable().first, query);
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text(title).hitTestable(), findsOneWidget, reason: query);
    }
    await tester.tap(find.byTooltip('Clear'));
    await settle(tester);
    expect(find.text('To-do List').hitTestable(), findsOneWidget, reason: 'all tools again');
    await tester.tap(find.text('Money').hitTestable().first);
    await settle(tester);
    expect(find.text('To-do List'), findsNothing);
    expect(find.text('Income & Expenses').hitTestable(), findsOneWidget);
  });

  group('foldable', () {
    const folded = Size(380, 840), open = Size(841, 701);
    Future<void> fold(WidgetTester tester, Size size, [List<DisplayFeature> features = const []]) async {
      tester.view
        ..physicalSize = size
        ..displayFeatures = features;
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
    }

    testWidgets('rail when open, bar when closed', (tester) async {
      await start(tester, size: folded);
      expect(find.byType(NavigationRail), findsNothing);
      await fold(tester, open);
      expect(find.byType(NavigationRail), findsOneWidget);
      await fold(tester, folded);
      expect(find.byType(NavigationRail), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a half-written note survives unfolding and folding', (tester) async {
      await start(tester, size: folded, data: false);
      await tester.ensureVisible(find.text('New note'));
      await tester.pump();
      await tester.tap(find.text('New note'));
      await settle(tester);
      await tester.enterText(find.byType(TextFormField).first, 'Half written');
      await fold(tester, open);
      expect(find.text('Half written'), findsOneWidget);
      expect(find.byType(NavigationRail).hitTestable(), findsOneWidget, reason: 'list and note are side by side');
      // Opening something else must ask first, not throw the text away.
      await tester.tap(find.text('Health').hitTestable().first);
      await settle(tester);
      expect(find.text('Discard changes?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await settle(tester);
      await fold(tester, folded);
      expect(find.text('Half written').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('tools open beside the list and replace each other', (tester) async {
      await start(tester, size: open);
      await tester.tap(find.text('Money').hitTestable().first);
      await settle(tester);
      await findTool(tester, 'Loan Details');
      await tester.tap(find.text('Loan Details').hitTestable());
      await settle(tester);
      expect(find.text('Home loan').hitTestable(), findsOneWidget);
      expect(tester.getTopLeft(find.text('Home loan')).dx, greaterThan(340));
      await findTool(tester, 'Savings Tracker');
      await tester.tap(find.text('Savings Tracker').hitTestable().first);
      await settle(tester);
      expect(find.text('New motorcycle').hitTestable(), findsOneWidget);
      expect(find.text('Home loan'), findsNothing);
      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(find.text('New motorcycle'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('book posture keeps the open tool off the hinge', (tester) async {
      await start(tester, size: open);
      await fold(tester, open, const [DisplayFeature(bounds: Rect.fromLTRB(410, 0, 431, 701), type: DisplayFeatureType.hinge, state: DisplayFeatureState.postureHalfOpened)]);
      await tester.tap(find.text('Money').hitTestable().first);
      await settle(tester);
      await findTool(tester, 'Loan Details');
      await tester.tap(find.text('Loan Details').hitTestable());
      await settle(tester);
      expect(tester.getTopLeft(find.text('Home loan')).dx, greaterThanOrEqualTo(431));
      expect(tester.getTopRight(find.byType(NavigationRail)).dx, lessThan(410));
      expect(tester.takeException(), isNull);
    });

    testWidgets('water settings say how much each reminder asks for', (tester) async {
      final env = await start(tester, size: const Size(701, 1400));
      env.services.detailNavigator.currentState!.push(MaterialPageRoute<void>(builder: toolById('water')!.build));
      await settle(tester);
      await tester.tap(find.byTooltip('Water settings'));
      await settle(tester);
      await tester.tap(find.text('Water reminders'));
      await settle(tester);
      // 8 AM to 9 PM, every 2 hours.
      await tester.enterText(find.byType(TextFormField).hitTestable().first, '4200');
      await tester.pump();
      expect(find.text('7 reminders a day, about 600 ml each'), findsOneWidget);
      expect(find.text('Glass size'), findsNothing);
      await tester.ensureVisible(find.text('Save'));
      await tester.tap(find.text('Save'));
      await settle(tester);
      expect(find.textContaining('1 glass ('), findsOneWidget);
      expect(find.textContaining(RegExp('Next: |I did not see|No more water')), findsWidgets);
      await settle(tester); // The reminders are planned after the sheet closes.
      expect(tester.takeException(), isNull);
    });

    testWidgets('tabletop posture shows progress above the hinge and keeps inputs', (tester) async {
      const hinge = [DisplayFeature(bounds: Rect.fromLTRB(0, 420, 701, 421), type: DisplayFeatureType.fold, state: DisplayFeatureState.postureHalfOpened)];
      final env = await start(tester, size: const Size(701, 841));
      env.services.detailNavigator.currentState!.push(MaterialPageRoute<void>(builder: toolById('water')!.build));
      await settle(tester);
      await fold(tester, const Size(701, 841), hinge);
      expect(tester.getBottomLeft(find.text('1500 ml').first).dy, lessThan(420));
      expect(tester.getTopLeft(find.textContaining('1 glass')).dy, greaterThan(420));
      await fold(tester, const Size(701, 841));
      env.services.detailNavigator.currentState!.push(MaterialPageRoute<void>(builder: toolById('gst')!.build));
      await settle(tester);
      await tester.enterText(find.byType(TextFormField).hitTestable().first, '1000');
      await fold(tester, const Size(701, 841), hinge);
      expect(find.text('1000'), findsOneWidget);
      await tester.ensureVisible(find.text('Calculate'));
      await tester.pump();
      await tester.tap(find.text('Calculate'));
      await settle(tester);
      expect(tester.getBottomLeft(find.text('₹1,180')).dy, lessThan(420));
      expect(tester.takeException(), isNull);
    });
  });
}
