// Draws the Play Store screenshots for phones, 7-inch and 10-inch tablets from
// the app's real screens, filled with the samples of demo_main.dart:
//   flutter test tool/store_screenshots_test.dart
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
// Comes with flutter_launcher_icons.
// ignore: depend_on_referenced_packages
import 'package:image/image.dart' as img;
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';
import 'package:maviq/app.dart';
import 'package:maviq/core/theme/motion.dart';
import 'package:maviq/core/widgets/adaptive.dart';
import 'package:maviq/core/widgets/logo.dart';
import 'package:maviq/features/detection/inbox.dart';
import 'package:maviq/features/settings/about_screens.dart';
import 'package:maviq/shared/services/app_services.dart';

import '../test/helpers.dart';
import 'demo_main.dart' show fillSamples;

const _out = 'assets/store/screenshots';

/// A kind of screenshot: the [screen] the app runs on in logical pixels, and the
/// [canvas] of the finished picture, where that screen is drawn [width] wide.
class _Device {
  const _Device(this.name, {required this.folder, required this.screen, required this.canvas, required this.width, required this.top, this.status = 28, this.phone = false});
  final String name, folder;
  final Size screen, canvas;
  final double width, top, status;
  final bool phone;
  bool get wide => canvas.width > canvas.height;

  /// Picture pixels for each logical pixel of the app.
  double get scale => width / screen.width;
}

const _devices = [
  _Device('phone', folder: _out, screen: Size(400, 800), canvas: Size(1080, 1920), width: 694, top: 430, status: 40, phone: true),
  _Device('7-inch tablet', folder: '$_out/tablet_7', screen: Size(600, 960), canvas: Size(1080, 1920), width: 850, top: 430),
  _Device('10-inch tablet', folder: '$_out/tablet_10', screen: Size(1280, 800), canvas: Size(2560, 1440), width: 1584, top: 356),
];

/// One finished picture. [open] brings the app to the screen it shows.
class _Shot {
  const _Shot(this.name, this.title, this.subtitle, this.colors, this.open);
  final String name, title, subtitle;
  final List<Color> colors;
  final Future<void> Function(WidgetTester, AppServices) open;
}

const _blue = [Color(0xFF2E93F5), Color(0xFF1556B0), Color(0xFF0C2456)];
const _teal = [Color(0xFF22B8CF), Color(0xFF0B6E99), Color(0xFF0A2F55)];
const _orange = [Color(0xFFFF9A4D), Color(0xFFD8591C), Color(0xFF6E2406)];
const _green = [Color(0xFF38C98F), Color(0xFF0F8059), Color(0xFF063D2E)];
const _violet = [Color(0xFF8C7BFF), Color(0xFF5140C4), Color(0xFF221A66)];
const _night = [Color(0xFF3B5BA9), Color(0xFF1A2F6B), Color(0xFF0A1433)];

final _shots = [
  _Shot('01_home', 'Your whole day\nin one app', 'Money, health and daily life', _blue, (t, s) async {}),
  _Shot('02_expenses', 'See where your\nmoney goes', 'Track income and expenses', _teal, (t, s) => _tool(t, s, 'expenses', tab: 'money')),
  _Shot('03_payments', 'Never miss\na bill again', 'Reminders for every due date', _violet, (t, s) => _tool(t, s, 'payments', tab: 'money')),
  _Shot('04_reports', 'Clear reports,\nevery month', 'Charts you can share as PDF', _blue, (t, s) => _tool(t, s, 'reports', tab: 'money')),
  _Shot('05_daily', 'Plan your day\nwith ease', 'To-dos, notes, shopping, medicine', _orange, (t, s) => _tab(t, s, 'daily', beside: 'todo')),
  _Shot('06_health', 'Healthy habits,\nevery day', 'Water, steps, weight and BMI', _green, (t, s) => _tab(t, s, 'health', beside: 'water')),
  _Shot('07_emi', 'Know your EMI\nin seconds', 'Loan, GST, interest, age and more', _violet, (t, s) async {
    await _tool(t, s, 'emi');
    for (final (i, v) in const ['500000', '9.5', '5'].indexed) {
      await t.enterText(find.byType(TextFormField).at(i), v);
    }
    await t.tap(find.text('Calculate'));
  }),
  _Shot('08_private', 'Your data stays\non your phone', 'No account. No ads. No tracking.', _night, (t, s) async {
    await _tab(t, s, 'settings');
    s.detailNavigator.currentState!.push(RevealRoute<void>(builder: (_) => const PrivacyScreen()));
  }),
];

/// Opens a tool. On a wide tablet it shows beside [tab].
Future<void> _tool(WidgetTester t, AppServices s, String id, {String? tab}) async {
  if (tab != null) await _tab(t, s, tab);
  openToolFromNotification(s, id);
  await _settle(t);
}

/// Opens a tab, and the tool [beside] it where there is room for both.
Future<void> _tab(WidgetTester t, AppServices s, String icon, {String? beside}) async {
  await t.tap(find.byKey(ValueKey('tab_$icon')));
  await _settle(t);
  if (beside != null && WindowInfo(size: t.view.physicalSize).canSplit) await _tool(t, s, beside);
}

/// Lets database work, icons and animations finish.
Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 12; i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 25)));
    await t.pump(const Duration(milliseconds: 300));
  }
}

Future<ui.Image> _capture(WidgetTester t, GlobalKey key, double ratio) async =>
    (await t.runAsync(() => (key.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage(pixelRatio: ratio)))!;

void main() {
  setUpAll(() async {
    await initializeDateFormatting();
    final fonts = jsonDecode(await rootBundle.loadString('FontManifest.json')) as List;
    for (final f in fonts.cast<Map<String, dynamic>>()) {
      final loader = FontLoader(f['family'] as String);
      for (final a in f['fonts'] as List) {
        loader.addFont(rootBundle.load((a as Map)['asset'] as String));
      }
      await loader.load();
    }
  });

  for (final (device, shot) in [for (final d in _devices) for (final s in _shots) (d, s)]) {
    testWidgets('${device.name} ${shot.name}', (t) async {
      debugDisableShadows = false;
      try {
        t.view
          ..devicePixelRatio = 1
          ..physicalSize = device.screen
          ..padding = FakeViewPadding(top: device.status)
          ..viewPadding = FakeViewPadding(top: device.status);
        addTearDown(t.view.reset);
        final env = (await t.runAsync(() async {
          final e = await createEnv(noIsolate: true);
          await fillSamples(e.services);
          e.inbox.now = const InboxStatus(allowed: true, on: true, smsApp: 'Messages');
          await e.services.detection.configure(on: true);
          await e.services.detection.check();
          return e;
        }))!;
        addTearDown(env.close);

        final app = GlobalKey();
        await t.pumpWidget(RepaintBoundary(key: app, child: MaviqApp(services: env.services, showSplash: false)));
        await _settle(t);
        await shot.open(t, env.services);
        await _settle(t);
        final image = await _capture(t, app, 3);

        t.view
          ..physicalSize = device.canvas
          ..resetPadding()
          ..resetViewPadding();
        final poster = GlobalKey();
        await t.pumpWidget(RepaintBoundary(key: poster, child: _Poster(device, shot, image)));
        await t.pump();
        final png = await _capture(t, poster, 1);
        await t.runAsync(() async {
          // Google Play wants screenshots without an alpha channel.
          final rgba = (await png.toByteData())!;
          final rgb = img.Image.fromBytes(width: png.width, height: png.height, bytes: rgba.buffer, numChannels: 4).convert(numChannels: 3);
          final file = File('${device.folder}/${shot.name}.png')..createSync(recursive: true);
          file.writeAsBytesSync(img.encodePng(rgb));
        });
        await t.pumpWidget(const SizedBox());
      } finally {
        debugDisableShadows = true;
      }
    });
  }
}

class _Poster extends StatelessWidget {
  const _Poster(this.device, this.shot, this.image);
  final _Device device;
  final _Shot shot;
  final ui.Image image;

  String get title {
    final text = device.phone ? shot.title : shot.title.replaceAll('phone', 'tablet');
    return device.wide ? text.replaceAll('\n', ' ') : text;
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.ltr,
    child: DefaultTextStyle(
      style: const TextStyle(fontFamily: 'PlusJakartaSans', color: Colors.white, decoration: TextDecoration.none),
      textAlign: TextAlign.center,
      child: CustomPaint(
        painter: _Backdrop(shot.colors),
        child: Stack(
          children: [
            Positioned(
              top: device.wide ? 44 : 64,
              left: 0,
              right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const CustomPaint(size: Size.square(46), painter: LogoPainter(background: false)),
                  const SizedBox(width: 10),
                  Text(
                    'MAVIQ',
                    style: TextStyle(fontSize: 30, letterSpacing: 5, fontWeight: FontWeight.w700, color: Colors.white.withValues(alpha: 0.92)),
                  ),
                ],
              ),
            ),
            Positioned(
              top: device.wide ? 104 : 128,
              left: 40,
              right: 40,
              height: device.wide ? 130 : 196,
              child: Center(
                child: Text(title, style: TextStyle(fontSize: device.wide ? 104 : 86, height: 1.08, letterSpacing: -2, fontWeight: FontWeight.w800)),
              ),
            ),
            Positioned(
              top: device.wide ? 252 : 340,
              left: 40,
              right: 40,
              child: Text(shot.subtitle, style: TextStyle(fontSize: device.wide ? 44 : 38, fontWeight: FontWeight.w500, color: Colors.white.withValues(alpha: 0.88))),
            ),
            Positioned(top: device.top, left: 0, right: 0, child: Center(child: _Body(device, image))),
          ],
        ),
      ),
    ),
  );
}

/// The screen inside a plain dark device body, with a status bar drawn on top.
class _Body extends StatelessWidget {
  const _Body(this.device, this.image);
  final _Device device;
  final ui.Image image;

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFF16233F), body = Color(0xFF0B1020);
    final k = device.scale, bezel = device.phone ? 15.0 : 26.0, corner = device.phone ? 66.0 : 30.0;
    final bar = device.status * k;
    return Container(
      padding: EdgeInsets.all(bezel),
      decoration: BoxDecoration(
        color: body,
        borderRadius: BorderRadius.circular(corner + bezel + 2),
        border: Border.all(color: const Color(0xFF55627F), width: 3),
        boxShadow: const [
          BoxShadow(color: Color(0x73000A24), blurRadius: 90, offset: Offset(0, 40)),
          BoxShadow(color: Color(0x40FFFFFF), blurRadius: 60, spreadRadius: -6),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(corner),
        child: SizedBox(
          width: device.width,
          height: device.screen.height * k,
          child: Stack(
            children: [
              Positioned.fill(child: RawImage(image: image, fit: BoxFit.fill, filterQuality: FilterQuality.high)),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: bar,
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: (device.phone ? 26 : 20) * k),
                  child: Row(
                    children: [
                      // The screens show the real time too, so the two agree.
                      Text(DateFormat('h:mm').format(DateTime.now()), style: TextStyle(fontSize: 14 * k, fontWeight: FontWeight.w700, color: ink)),
                      const Spacer(),
                      Icon(Icons.signal_cellular_alt_rounded, size: 16.5 * k, color: ink),
                      SizedBox(width: 3 * k),
                      RotatedBox(quarterTurns: 1, child: Icon(Icons.battery_full_rounded, size: 17.5 * k, color: ink)),
                    ],
                  ),
                ),
              ),
              if (device.phone)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: bar,
                  child: Center(
                    child: Container(width: 30, height: 30, decoration: const BoxDecoration(color: body, shape: BoxShape.circle)),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A deep gradient with soft lights and the rising sun of the logo.
class _Backdrop extends CustomPainter {
  const _Backdrop(this.colors);
  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    final all = Offset.zero & size;
    canvas.drawRect(all, Paint()..shader = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: colors).createShader(all));
    void light(Offset at, double r, Color c) => canvas.drawCircle(at, r, Paint()..shader = RadialGradient(colors: [c, c.withValues(alpha: 0)]).createShader(Rect.fromCircle(center: at, radius: r)));
    light(Offset(size.width * 0.9, size.height * 0.2), size.longestSide * 0.32, Colors.white.withValues(alpha: 0.20));
    light(Offset(size.width * 0.06, size.height * 0.78), size.longestSide * 0.33, colors.first.withValues(alpha: 0.60));

    // Sun rays behind the device.
    final sun = Offset(size.width / 2, size.height * 0.47), far = size.longestSide * 0.9;
    final ray = Paint()..color = Colors.white.withValues(alpha: 0.05);
    for (var i = 0; i < 18; i++) {
      final a = i * math.pi / 9;
      canvas.drawPath(
        Path()
          ..moveTo(sun.dx, sun.dy)
          ..lineTo(sun.dx + far * math.cos(a - 0.075), sun.dy + far * math.sin(a - 0.075))
          ..lineTo(sun.dx + far * math.cos(a + 0.075), sun.dy + far * math.sin(a + 0.075))
          ..close(),
        ray,
      );
    }
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..color = Colors.white.withValues(alpha: 0.14);
    for (final r in const [0.27, 0.355, 0.44]) {
      canvas.drawCircle(Offset(size.width / 2, size.height * 0.58), size.longestSide * r, ring);
    }
  }

  @override
  bool shouldRepaint(_Backdrop old) => old.colors != colors;
}
