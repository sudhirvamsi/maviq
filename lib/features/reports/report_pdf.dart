import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../core/l10n/l10n.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/money.dart';
import '../expenses/money_transaction.dart';

/// Draws the report with Flutter's own text engine and embeds each page as an
/// image. The PDF library cannot join Telugu letters, Flutter can.
Future<Uint8List> buildReportPdf({required DateTime month, required MonthSummary summary, required List<MoneyTransaction> transactions, required Currency currency, required L10n l10n}) async {
  final pages = _Pages();
  await pages.start();
  pages
    ..text('MAVIQ', size: 13, color: AppColors.gold, weight: FontWeight.w700)
    ..text(l10n.t('Monthly report'), size: 26, weight: FontWeight.w700)
    ..text(l10n.month(month), size: 15, color: _Pages.grey)
    ..gap(14)
    ..row(l10n.t('Total income'), currency.minor(summary.income), color: AppColors.income)
    ..row(l10n.t('Total expenses'), currency.minor(summary.expense), color: AppColors.expense)
    ..row(l10n.t('Savings'), currency.minor(summary.balance), bold: true)
    ..gap(16);
  if (summary.byCategory.isNotEmpty) {
    pages.text(l10n.t('Spending by category'), size: 16, weight: FontWeight.w700);
    for (final (i, e) in summary.byCategory.entries.indexed) {
      await pages.need(34);
      pages.bar(l10n.t(e.key), '${currency.minor(e.value)}  (${(e.value * 100 / summary.expense).round()}%)', e.value / summary.expense, AppColors.series[i % AppColors.series.length]);
    }
    pages.gap(16);
  }
  if (transactions.isNotEmpty) {
    await pages.need(60);
    pages.text(l10n.t('Transactions'), size: 16, weight: FontWeight.w700);
    for (final t in transactions) {
      await pages.need(24);
      final label = [l10n.dayMonth(t.date), l10n.t(t.category), l10n.t(t.method), if (t.note.isNotEmpty) t.note].join('  ·  ');
      pages.row(label, '${t.isIncome ? '+' : '−'}${currency.minor(t.amount)}', color: t.isIncome ? AppColors.income : null, size: 10.5);
    }
  }
  final images = await pages.finish();
  final doc = pw.Document(title: 'MAVIQ ${month.year}-${month.month}', creator: 'MAVIQ');
  for (final png in images) {
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: pw.EdgeInsets.zero,
        build: (_) => pw.Image(pw.MemoryImage(png), fit: pw.BoxFit.fill),
      ),
    );
  }
  return doc.save();
}

class _Pages {
  static const grey = Color(0xFF5A6862), _ink = Color(0xFF17231F);
  static const _w = 595.0, _h = 842.0, _margin = 44.0, _scale = 2.5;
  final _done = <Uint8List>[];
  late ui.PictureRecorder _recorder;
  late Canvas _canvas;
  double _y = _margin;

  Future<void> start() async {
    _recorder = ui.PictureRecorder();
    _canvas = Canvas(_recorder)..scale(_scale);
    _canvas.drawRect(const Rect.fromLTWH(0, 0, _w, _h), Paint()..color = Colors.white);
    _canvas.drawRect(const Rect.fromLTWH(0, 0, _w, 8), Paint()..color = AppColors.brand);
    _y = _margin;
  }

  Future<void> _end() async {
    _paint('${_done.length + 1}', _margin, _h - 30, _w - _margin * 2, 9, grey, FontWeight.w400, TextAlign.center);
    final picture = _recorder.endRecording();
    final image = await picture.toImage((_w * _scale).round(), (_h * _scale).round());
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    picture.dispose();
    _done.add(data!.buffer.asUint8List());
  }

  /// Starts a new page if [height] would not fit.
  Future<void> need(double height) async {
    if (_y + height <= _h - _margin - 10) return;
    await _end();
    await start();
  }

  Future<List<Uint8List>> finish() async {
    await _end();
    return _done;
  }

  double _paint(String s, double x, double y, double width, double size, Color color, FontWeight weight, [TextAlign align = TextAlign.left]) {
    final p = TextPainter(
      text: TextSpan(
        text: s,
        style: TextStyle(fontFamily: 'PlusJakartaSans', fontSize: size, color: color, fontWeight: weight),
      ),
      textDirection: TextDirection.ltr,
      textAlign: align,
      maxLines: 1,
      ellipsis: '…',
    )..layout(minWidth: align == TextAlign.left ? 0 : width, maxWidth: width);
    p.paint(_canvas, Offset(x, y));
    final h = p.height;
    p.dispose();
    return h;
  }

  void gap(double h) => _y += h;

  void text(String s, {double size = 12, Color color = _ink, FontWeight weight = FontWeight.w400}) => _y += _paint(s, _margin, _y, _w - _margin * 2, size, color, weight) + 4;

  void row(String label, String value, {Color? color, bool bold = false, double size = 13}) {
    final weight = bold ? FontWeight.w700 : FontWeight.w400;
    final h = _paint(label, _margin, _y, 360, size, _ink, weight);
    _paint(value, _margin + 360, _y, _w - _margin * 2 - 360, size, color ?? _ink, bold ? FontWeight.w700 : FontWeight.w600, TextAlign.right);
    _y += h + 5;
    _canvas.drawLine(Offset(_margin, _y - 2), Offset(_w - _margin, _y - 2), Paint()..color = const Color(0xFFE6E0D2));
  }

  void bar(String label, String value, double share, Color color) {
    final h = _paint(label, _margin, _y, 300, 11, _ink, FontWeight.w600);
    _paint(value, _margin + 300, _y, _w - _margin * 2 - 300, 11, _ink, FontWeight.w400, TextAlign.right);
    _y += h + 2;
    const width = _w - _margin * 2;
    _canvas.drawRRect(RRect.fromLTRBR(_margin, _y, _margin + width, _y + 6, const Radius.circular(3)), Paint()..color = const Color(0xFFEFEADD));
    _canvas.drawRRect(RRect.fromLTRBR(_margin, _y, _margin + width * share, _y + 6, const Radius.circular(3)), Paint()..color = color);
    _y += 14;
  }
}
