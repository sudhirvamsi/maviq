import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/l10n.dart';
import '../../core/theme/worlds.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/glass.dart';
import '../../shared/providers/settings_provider.dart';
import 'accounts_screen.dart';
import 'bank_account.dart';
import 'bank_account_provider.dart';
import 'card_details.dart';
import 'card_details_card.dart';

/// The colour of each card's glass, and the dark ink that is readable on it.
const _looks = [
  (Color(0xFF1C7BE0), Color(0xFF0C2A5E)),
  (Color(0xFFD65BA0), Color(0xFF4A1740)),
  (Color(0xFF0FA3B8), Color(0xFF07404F)),
  (Color(0xFF17A673), Color(0xFF06402F)),
  (Color(0xFF7A5AE8), Color(0xFF2C1C6B)),
  (Color(0xFFE0605E), Color(0xFF5C1720)),
];

/// A bank account drawn as a bank card: its ATM card's company, type and last
/// digits if one was entered, otherwise the last digits of the account. Full
/// numbers are never on it.
class BankCard extends StatelessWidget {
  const BankCard(this.account, {super.key, this.menu});
  final BankAccount account;
  final Widget? menu;

  @override
  Widget build(BuildContext context) {
    final (tint, ink) = _looks[((account.id ?? 1) - 1) % _looks.length];
    final text = Theme.of(context).textTheme, scheme = Theme.of(context).colorScheme;
    final name = context.select<SettingsProvider, String>((s) => s.userName).trim();
    final face = context.watch<BankAccountProvider>().faceOf(account), hasCard = face != null && face.hasCard;
    final balance = account.balance, digits = hasCard ? face.lastDigits : account.lastDigits;
    final radius = BorderRadius.circular(WorldStyle.radius);
    return Builder(
      builder: (context) => DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          // Only around the card: a shadow under it would show through the glass.
          boxShadow: [BoxShadow(color: tint.withValues(alpha: 0.28), blurRadius: 20, blurStyle: BlurStyle.outer)],
        ),
        child: Glass(
          shape: RoundedRectangleBorder(borderRadius: radius),
          onTap: () => openAccount(context, account),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: radius,
              gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [tint.withValues(alpha: 0.34), tint.withValues(alpha: 0.10), tint.withValues(alpha: 0.26)], stops: const [0, 0.55, 1]),
            ),
            child: ClipRRect(
              borderRadius: radius,
              child: CustomPaint(
                painter: _WorldMap(ink.withValues(alpha: 0.09)),
                child: CustomPaint(
                  painter: const _Shine(),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 212),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 48),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    account.bank.toUpperCase(),
                                    semanticsLabel: account.bank,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: text.titleMedium?.copyWith(color: ink, fontWeight: FontWeight.w600),
                                  ),
                                ),
                                if (menu != null)
                                  Transform.translate(
                                    offset: const Offset(12, 0),
                                    child: Theme(
                                      data: Theme.of(context).copyWith(colorScheme: scheme.copyWith(onSurfaceVariant: ink)),
                                      child: menu!,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          Row(
                            children: [
                              const CustomPaint(size: Size(42, 32), painter: _Chip()),
                              const Spacer(),
                              if (hasCard)
                                DecoratedBox(
                                  decoration: ShapeDecoration(shape: const StadiumBorder(), color: ink.withValues(alpha: 0.14)),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                                    child: Text(cardKindName(context, face.kind), style: text.labelMedium?.copyWith(color: ink)),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              '••••   ••••   ••••   ${digits.padLeft(4, '•')}',
                              semanticsLabel: digits.isEmpty ? '' : context.t(hasCard ? 'Card ending in {n}' : 'Account ending in {n}', {'n': digits.split('').join(' ')}),
                              maxLines: 1,
                              style: TextStyle(color: ink, fontSize: 19, letterSpacing: 2.5, fontWeight: FontWeight.w600),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Expanded(
                                flex: 3,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text([context.t('Balance'), if (hasCard && account.lastDigits.isNotEmpty) 'A/c ··${account.lastDigits}'].join(' · '), style: text.bodySmall?.copyWith(color: ink.withValues(alpha: 0.85))),
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        balance == null ? '—' : context.watch<SettingsProvider>().currency.minor(balance),
                                        style: TextStyle(color: ink, fontSize: 22, fontWeight: FontWeight.w600),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (name.isNotEmpty || face?.network != null) ...[
                                const SizedBox(width: 12),
                                Expanded(
                                  flex: 2,
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerRight,
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.end,
                                      children: [
                                        if (face?.network case final network?) NetworkMark(network, ink: ink, size: 22),
                                        if (name.isNotEmpty)
                                          Text(
                                            name.toUpperCase(),
                                            semanticsLabel: name,
                                            maxLines: 1,
                                            style: text.labelLarge?.copyWith(color: ink),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          Text(balanceNote(context, account), style: text.bodySmall?.copyWith(color: ink.withValues(alpha: 0.85))),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The user's bank cards side by side, for the Money tab. Without any, the
/// invitation to add one.
class BankCardStrip extends StatelessWidget {
  const BankCardStrip({super.key, required this.onOpen});
  final void Function(BuildContext) onOpen;

  @override
  Widget build(BuildContext context) {
    final p = context.watch<BankAccountProvider>();
    if (p.items.isEmpty) return BanksCard(onOpen: onOpen);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Builder(
          builder: (context) => SectionTitle(context.t('Bank accounts'), action: context.t('See all'), onAction: () => onOpen(context)),
        ),
        LayoutBuilder(
          builder: (context, box) {
            // A part of the next card shows that there is more to the side.
            final width = p.items.length == 1 ? box.maxWidth.clamp(0.0, 420.0) : (box.maxWidth * 0.9).clamp(0.0, 360.0);
            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              padding: const EdgeInsets.only(bottom: 16),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (i, a) in p.items.indexed)
                      Padding(
                        key: ValueKey(a.id),
                        padding: EdgeInsets.only(left: i == 0 ? 0 : 12),
                        child: SizedBox(width: width, child: BankCard(a)),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

/// The card company's name in plain letters, or Mastercard's two circles.
class NetworkMark extends StatelessWidget {
  const NetworkMark(this.network, {super.key, required this.ink, this.size = 16});
  final CardNetwork network;
  final Color ink;
  final double size;

  @override
  Widget build(BuildContext context) => switch (network) {
    CardNetwork.mastercard => Semantics(
      label: network.label,
      child: CustomPaint(size: Size(size * 1.6, size), painter: const _Circles()),
    ),
    _ => Text(
      network == CardNetwork.amex ? 'AMEX' : network.label,
      semanticsLabel: network.label,
      style: TextStyle(color: ink, fontSize: size, height: 1.2, fontWeight: FontWeight.w800, fontStyle: FontStyle.italic),
    ),
  };
}

class _Circles extends CustomPainter {
  const _Circles();

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.height / 2;
    canvas
      ..drawCircle(Offset(r, r), r, Paint()..color = const Color(0xFFEB001B))
      ..drawCircle(Offset(size.width - r, r), r, Paint()..color = const Color(0xD9F79E1B));
  }

  @override
  bool shouldRepaint(_Circles old) => false;
}

class _Chip extends CustomPainter {
  const _Chip();

  @override
  void paint(Canvas canvas, Size size) {
    final box = RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(7));
    canvas.drawRRect(box, Paint()..shader = const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFF7D98B), Color(0xFFC79A3B)]).createShader(box.outerRect));
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = const Color(0x995E4210);
    final w = size.width, h = size.height;
    canvas
      ..drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(w * 0.32, h * 0.26, w * 0.68, h * 0.74), const Radius.circular(4)), line)
      ..drawLine(Offset(0, h / 2), Offset(w * 0.32, h / 2), line)
      ..drawLine(Offset(w * 0.68, h / 2), Offset(w, h / 2), line)
      ..drawLine(Offset(w / 2, 0), Offset(w / 2, h * 0.26), line)
      ..drawLine(Offset(w / 2, h * 0.74), Offset(w / 2, h), line);
  }

  @override
  bool shouldRepaint(_Chip old) => false;
}

/// Light falling across the glass.
class _Shine extends CustomPainter {
  const _Shine();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    void band(double from, double to, double alpha) => canvas.drawPath(
      Path()..addPolygon([Offset(w * from, 0), Offset(w * to, 0), Offset(w * to - h * 0.6, h), Offset(w * from - h * 0.6, h)], true),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: alpha),
            Colors.white.withValues(alpha: 0),
          ],
        ).createShader(Offset.zero & size),
    );
    band(0.56, 0.80, 0.38);
    band(0.84, 0.89, 0.30);
  }

  @override
  bool shouldRepaint(_Shine old) => false;
}

/// The world in dots, behind the text.
class _WorldMap extends CustomPainter {
  const _WorldMap(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final columns = _land.first.length;
    final step = (size.width - 24) / columns, top = (size.height - step * _land.length) / 2;
    final paint = Paint()..color = color;
    for (final (y, row) in _land.indexed) {
      for (var x = 0; x < columns; x++) {
        if (row[x] == '#') canvas.drawCircle(Offset(12 + (x + 0.5) * step, top + (y + 0.5) * step), step * 0.34, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_WorldMap old) => old.color != color;
}

/// Made from the public domain land shapes of Natural Earth.
const _land = [
  '.........##.....#.......########................#......######...............',
  '.#####..#..####.....##...######..........###.......####################..##.',
  '##################..###..###...##......##.##.###############################',
  '################....#.....#...........##.#################################..',
  '..#....#########....###............#...#..#########################....#....',
  '........################..........###.##############################..#.....',
  '.........#############..#...........################################........',
  '..........#############.............#######..##.##################..........',
  '..........###########..............##.##.#.####.#################...........',
  '..........##########...............#.##...#####################.#.#.........',
  '...........########...............######....###################.............',
  '............####..................#############.###############.............',
  '.............##....#.............###########.####..###########..............',
  '..............#..#...............################...###..###................',
  '...............##................############.##....##....##................',
  '.................................#############.......#.....#................',
  '...................#####..........#############................#............',
  '....................#####.............#########..........##..#..............',
  '...................#######............########............#.###.............',
  '...................#########...........######.................#...##.#......',
  '...................##########..........######......................##.......',
  '....................########...........######....................#.#........',
  '.....................#######...........######.#................#####........',
  '.....................#######...........#####..#...............#######.......',
  '.....................#####..............####..#..............#########......',
  '.....................#####..............###..................#########......',
  '.....................####...............##....................#...###.......',
  '.....................###...........................................##.....#.',
  '....................##..............................................#.......',
  '....................##...................................................#..',
  '....................##......................................................',
  '.....................#......................................................',
];
