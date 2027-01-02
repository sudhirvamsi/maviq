import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/l10n.dart';
import '../../core/widgets/common.dart';
import '../assistant/assistant_provider.dart';
import '../assistant/assistant_texts.dart';
import '../assistant/widgets/hospital_card.dart';
import '../assistant/widgets/language_picker.dart';
import 'sky_scene.dart';
import 'weather.dart';
import 'weather_provider.dart';
import 'weather_texts.dart';

IconData skyIcon(Sky s, {bool night = false}) => switch (s) {
  Sky.clear => night ? Icons.nightlight_round : Icons.wb_sunny_rounded,
  Sky.cloudy => Icons.cloud_rounded,
  Sky.fog => Icons.foggy,
  Sky.rain => Icons.water_drop_rounded,
  Sky.storm => Icons.thunderstorm_rounded,
  Sky.snow => Icons.ac_unit_rounded,
};

Color _tint(Sky s, {bool night = false}) => switch (s) {
  Sky.clear when !night => const Color(0xFFFFD968),
  Sky.storm => const Color(0xFFFFD968),
  Sky.rain => const Color(0xFF9CD3FF),
  _ => Colors.white,
};

/// The sky of this place filling the screen, the forecast on glass above it, and
/// what older people and children should take care of.
class WeatherScreen extends StatefulWidget {
  const WeatherScreen({super.key});
  @override
  State<WeatherScreen> createState() => _WeatherScreenState();
}

class _WeatherScreenState extends State<WeatherScreen> {
  @override
  void initState() {
    super.initState();
    final p = context.read<WeatherProvider>();
    // It notifies, which must wait for the first frame.
    WidgetsBinding.instance.addPostFrameCallback((_) => p.refresh());
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<WeatherProvider>(), language = context.select((AssistantProvider a) => a.language), texts = WeatherTexts(language), w = p.weather;
    final theme = Theme.of(context);
    final white = theme.copyWith(
      textTheme: theme.textTheme.apply(bodyColor: Colors.white, displayColor: Colors.white),
      iconTheme: const IconThemeData(color: Colors.white),
      textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(foregroundColor: Colors.white)),
    );
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Theme(
        data: white,
        child: Scaffold(
          extendBodyBehindAppBar: true,
          backgroundColor: SkyPainter.colors(Sky.clear, night: false).first,
          appBar: AppBar(
            systemOverlayStyle: SystemUiOverlayStyle.light,
            foregroundColor: Colors.white,
            titleTextStyle: theme.appBarTheme.titleTextStyle?.copyWith(color: Colors.white),
            title: Text(texts.title),
            actions: const [LanguageButton(), SizedBox(width: 4)],
          ),
          body: Stack(
            fit: StackFit.expand,
            children: [
              SkyScene(sky: w?.sky ?? Sky.clear, night: w?.night ?? false),
              Directionality(
                textDirection: language.rightToLeft ? TextDirection.rtl : TextDirection.ltr,
                child: SafeArea(
                  bottom: false,
                  child: MaxWidth(
                    child: RefreshIndicator(
                      onRefresh: () => p.refresh(force: true),
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: EdgeInsets.fromLTRB(16, 8, 16, 28 + MediaQuery.paddingOf(context).bottom),
                        children: w == null ? [_Ask(p, texts)] : _forecast(context, white.textTheme, p, w, texts),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _forecast(BuildContext context, TextTheme style, WeatherProvider p, Weather w, WeatherTexts texts) {
    final now = p.now, hours = w.ahead(now);
    final days = w.days.where((d) => !d.date.isBefore(DateTime(now.year, now.month, now.day))).toList();
    final low = days.map((d) => d.low).fold(99.0, math.min), high = days.map((d) => d.high).fold(-99.0, math.max);
    return [
      const SizedBox(height: 12),
      if (p.place != null) _Place(p.place!, style),
      FittedBox(
        fit: BoxFit.scaleDown,
        child: Text('${w.temperature.round()}°', style: style.displayLarge?.copyWith(fontSize: 96, fontWeight: FontWeight.w300, height: 1.15)),
      ),
      Text(texts.sky(w.sky), textAlign: TextAlign.center, style: style.titleLarge),
      const SizedBox(height: 4),
      if (days.isNotEmpty)
        Text(
          '↑ ${days.first.high.round()}°   ↓ ${days.first.low.round()}°',
          textAlign: TextAlign.center,
          textDirection: TextDirection.ltr,
          style: style.titleMedium,
        ),
      const SizedBox(height: 24),
      if (p.problem != null) _Pane(child: _Problem(p, texts)),
      for (final c in w.cares(now))
        _Pane(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(header: true, child: Text(texts.care(c), style: style.titleLarge)),
              const SizedBox(height: 12),
              _Tips(Icons.elderly_rounded, texts.older, texts.tipsOlder(c, night: w.night)),
              const Divider(height: 24, color: Colors.white24),
              _Tips(Icons.child_care_rounded, texts.child, texts.tipsChild(c, night: w.night)),
            ],
          ),
        ),
      _Pane(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            children: [
              for (final (i, h) in hours.indexed)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Column(
                    children: [
                      Text(i == 0 ? texts.now : TimeOfDay.fromDateTime(h.at).format(context).replaceFirst(':00', ''), style: style.bodySmall),
                      const SizedBox(height: 8),
                      Icon(skyIcon(h.sky, night: h.at.hour < 6 || h.at.hour >= 19), color: _tint(h.sky, night: h.at.hour < 6 || h.at.hour >= 19)),
                      Text(h.rainChance >= 20 ? '${h.rainChance}%' : ' ', style: style.labelSmall?.copyWith(color: const Color(0xFFBFE3FF))),
                      Text('${h.temperature.round()}°', style: style.titleMedium),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
      _Pane(
        child: Column(
          children: [
            for (final (i, d) in days.indexed)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 7),
                child: Row(
                  children: [
                    Expanded(flex: 4, child: Text(i == 0 ? texts.today : context.l10n.dayMonth(d.date), style: style.titleSmall)),
                    Icon(skyIcon(d.sky), color: _tint(d.sky), size: 22),
                    Expanded(flex: 2, child: Text(d.rainChance >= 20 ? '${d.rainChance}%' : '', textAlign: TextAlign.center, style: style.labelSmall?.copyWith(color: const Color(0xFFBFE3FF)))),
                    Text('${d.low.round()}°', style: style.bodyMedium),
                    const SizedBox(width: 8),
                    Expanded(flex: 4, child: _Range(low, high, d.low, d.high)),
                    const SizedBox(width: 8),
                    Text('${d.high.round()}°', style: style.titleSmall),
                  ],
                ),
              ),
          ],
        ),
      ),
      _Pane(
        child: Column(
          children: [
            for (final (icon, label, value) in [
              (Icons.thermostat_rounded, texts.feels, '${w.feels.round()}°'),
              (Icons.umbrella_rounded, texts.rainChance, '${w.rainChance(now)}%'),
              (Icons.water_drop_outlined, texts.humidity, '${w.humidity}%'),
              (Icons.air_rounded, texts.wind, '${w.wind.round()} km/h'),
            ])
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 7),
                child: Row(
                  children: [
                    Icon(icon, size: 22),
                    const SizedBox(width: 12),
                    Expanded(child: Text(label, style: style.bodyLarge)),
                    Text(value, textDirection: TextDirection.ltr, style: style.titleMedium),
                  ],
                ),
              ),
          ],
        ),
      ),
      _Pane(child: Text(texts.note, style: style.bodyMedium)),
      // Open-Meteo is free on the condition that it is named and linked beside its
      // data. Kept quiet, but readable.
      Center(
        child: InkWell(
          onTap: () => openOutside(context, Uri.parse('https://open-meteo.com/')),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Text('Open-Meteo.com', textDirection: TextDirection.ltr, style: style.bodySmall?.copyWith(fontSize: 10, color: Colors.white.withValues(alpha: 0.6))),
          ),
        ),
      ),
    ];
  }
}

/// The city in a row of its own, and the part of it below.
class _Place extends StatelessWidget {
  const _Place(this.name, this.style);

  /// "Area, City", or only one of them.
  final String name;
  final TextTheme style;

  @override
  Widget build(BuildContext context) {
    final cut = name.lastIndexOf(', '), city = cut < 0 ? name : name.substring(cut + 2);
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.location_on_rounded, size: 22),
            const SizedBox(width: 6),
            Flexible(
              child: Text(city, maxLines: 2, overflow: TextOverflow.ellipsis, style: style.headlineSmall),
            ),
          ],
        ),
        if (cut > 0) ...[const SizedBox(height: 2), Text(name.substring(0, cut), textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: style.bodyMedium)],
      ],
    );
  }
}

/// Dark glass, on which white text is easy to read under any sky.
class _Pane extends StatelessWidget {
  const _Pane({required this.child, this.padding = const EdgeInsets.all(18)});
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    margin: const EdgeInsets.only(bottom: 12),
    padding: padding,
    decoration: BoxDecoration(
      color: const Color(0xFF0A1A33).withValues(alpha: 0.42),
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
    ),
    child: child,
  );
}

class _Tips extends StatelessWidget {
  const _Tips(this.icon, this.title, this.tips);
  final IconData icon;
  final String title;
  final List<String> tips;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 36),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: style.titleMedium),
              for (final tip in tips)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text('•  $tip', style: style.bodyLarge?.copyWith(height: 1.4)),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Where the day lies between the coldest and the hottest of the week.
class _Range extends StatelessWidget {
  const _Range(this.from, this.to, this.low, this.high);
  final double from, to, low, high;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: LayoutBuilder(
      builder: (_, box) {
        final scale = box.maxWidth / math.max(1, to - from);
        return Container(
          height: 5,
          alignment: AlignmentDirectional.centerStart,
          decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(3)),
          child: Container(
            width: math.max(5, (high - low) * scale),
            margin: EdgeInsetsDirectional.only(start: math.max(0, math.min((low - from) * scale, box.maxWidth - 5))),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(3), gradient: const LinearGradient(colors: [Color(0xFF8FD3FF), Color(0xFFFFD968)])),
          ),
        );
      },
    ),
  );
}

/// Before the first forecast: why the location is needed, and the button.
class _Ask extends StatelessWidget {
  const _Ask(this.p, this.texts);
  final WeatherProvider p;
  final WeatherTexts texts;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: 120),
      child: _Pane(
        child: p.busy
            ? const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator(color: Colors.white)))
            : p.problem != null
            ? _Problem(p, texts)
            : Column(
                children: [
                  Text(texts.hint, textAlign: TextAlign.center, style: style.titleMedium),
                  const SizedBox(height: 10),
                  Text(texts.why, textAlign: TextAlign.center, style: style.bodyMedium),
                  const SizedBox(height: 18),
                  FilledButton.icon(onPressed: p.allow, icon: const Icon(Icons.my_location_rounded), label: Text(AssistantTexts(texts.language).useLocation)),
                ],
              ),
      ),
    );
  }
}

class _Problem extends StatelessWidget {
  const _Problem(this.p, this.texts);
  final WeatherProvider p;
  final WeatherTexts texts;

  @override
  Widget build(BuildContext context) {
    final words = AssistantTexts(texts.language), refused = p.problem == WeatherProblem.refused;
    return Column(
      children: [
        Text(
          switch (p.problem!) {
            WeatherProblem.connection => texts.offline,
            WeatherProblem.location => words.locationOff,
            WeatherProblem.refused => words.locationRefused,
          },
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyLarge,
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: () => refused ? p.allow() : p.refresh(force: true),
          icon: Icon(refused ? Icons.my_location_rounded : Icons.refresh_rounded),
          label: Text(refused ? words.useLocation : words.tryAgain),
        ),
      ],
    );
  }
}
