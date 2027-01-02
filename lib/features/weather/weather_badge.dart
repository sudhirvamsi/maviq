import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../assistant/assistant_provider.dart';
import 'sky_scene.dart';
import 'weather.dart';
import 'weather_provider.dart';
import 'weather_texts.dart';

/// The weather now, small and moving, for the top corner of Home.
/// Lies on the glass of its parent.
class WeatherBadge extends StatefulWidget {
  const WeatherBadge({super.key, required this.onOpen});
  final void Function(BuildContext context) onOpen;
  @override
  State<WeatherBadge> createState() => _WeatherBadgeState();
}

class _WeatherBadgeState extends State<WeatherBadge> {
  late final AppLifecycleListener _life;

  @override
  void initState() {
    super.initState();
    final p = context.read<WeatherProvider>();
    // Does nothing until the user agreed to the location.
    _life = AppLifecycleListener(onResume: p.refresh);
    WidgetsBinding.instance.addPostFrameCallback((_) => p.refresh());
  }

  @override
  void dispose() {
    _life.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = context.watch<WeatherProvider>().weather, texts = WeatherTexts(context.select((AssistantProvider a) => a.language));
    final sky = w?.sky ?? Sky.cloudy;
    return Builder(
      builder: (context) => InkResponse(
        radius: 28,
        onTap: () => widget.onOpen(context),
        child: Tooltip(
          message: w == null ? texts.title : texts.sky(sky),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 5, 10, 5),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox.square(dimension: 40, child: SkyScene(sky: sky, night: w?.night ?? false, small: true, moving: w != null)),
                if (w != null) ...[
                  const SizedBox(width: 5),
                  Text(
                    '${w.temperature.round()}°',
                    // The corner has no room for more.
                    textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3),
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
