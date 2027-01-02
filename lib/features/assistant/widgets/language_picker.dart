import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/worlds.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/glass.dart';
import '../../home/tool_widgets.dart';
import '../assistant_provider.dart';
import '../assistant_texts.dart';
import '../services/symptom_guide.dart';

/// The language of the user's state with one tap, or any other by its own name.
class LanguagePicker extends StatefulWidget {
  const LanguagePicker({super.key, this.onDone});
  final VoidCallback? onDone;
  @override
  State<LanguagePicker> createState() => _LanguagePickerState();
}

class _LanguagePickerState extends State<LanguagePicker> {
  bool _busy = false, _failed = false;

  Future<void> _followState() async {
    setState(() {
      _busy = true;
      _failed = false;
    });
    final found = await context.read<AssistantProvider>().followState();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _failed = !found;
    });
    if (found) widget.onDone?.call();
  }

  @override
  Widget build(BuildContext context) {
    final a = context.watch<AssistantProvider>(), scheme = Theme.of(context).colorScheme, text = Theme.of(context).textTheme;
    final texts = AssistantTexts(a.language);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Icon(Icons.translate_rounded, size: 40, color: scheme.primary),
        const SizedBox(height: 8),
        Text('भाषा · Language · భాష · மொழி', textAlign: TextAlign.center, style: text.titleLarge),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: _busy ? null : _followState,
          icon: _busy
              ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2.5))
              : Icon(a.chosenLanguage != null && !a.languageByHand ? Icons.check_circle_rounded : Icons.my_location_rounded),
          label: Text(texts.useLocation, textAlign: TextAlign.center),
        ),
        const SizedBox(height: 8),
        Text(
          _failed ? texts.locationOff : texts.stateNote,
          textAlign: TextAlign.center,
          style: text.bodySmall?.copyWith(color: _failed ? scheme.error : scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 16),
        FlowGrid(
          minWidth: 100,
          maxColumns: 3,
          children: [
            for (final l in ReplyLanguage.choices)
              AppCard(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 16),
                color: l == a.chosenLanguage ? scheme.primaryContainer : null,
                onTap: () {
                  a.chooseLanguage(l);
                  widget.onDone?.call();
                },
                child: Text(l.label, textAlign: TextAlign.center, style: text.titleMedium),
              ),
          ],
        ),
      ],
    );
  }
}

/// Shows the language, and opens the picker to change it.
class LanguageButton extends StatelessWidget {
  const LanguageButton({super.key});

  @override
  Widget build(BuildContext context) => TextButton.icon(
    onPressed: () => showGlassSheet<void>(
      context: context,
      builder: (context) => WorldTheme(
        world: World.health,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: LanguagePicker(onDone: () => Navigator.of(context).pop()),
        ),
      ),
    ),
    icon: const Icon(Icons.translate_rounded, size: 20),
    label: Text(context.select((AssistantProvider a) => a.language).label),
  );
}
