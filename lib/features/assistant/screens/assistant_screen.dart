import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/widgets/common.dart';
import '../../../core/widgets/glass.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/worlds.dart';
import '../assistant_provider.dart';
import '../assistant_texts.dart';
import '../models/assistant_state.dart';
import '../services/symptom_guide.dart';
import '../widgets/assistant_orb.dart';
import '../widgets/language_picker.dart';
import '../widgets/message_bubble.dart';
import '../widgets/problem_grid.dart';
import '../widgets/send_button.dart';

/// Tap or type what is wrong, and get the right hospitals nearby.
class AssistantScreen extends StatefulWidget {
  const AssistantScreen({super.key});
  @override
  State<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends State<AssistantScreen> {
  late final _assistant = context.read<AssistantProvider>();
  final _input = TextEditingController();
  final _scroll = ScrollController();

  /// The newest message, and how many there were when it was last brought into view.
  final _newest = GlobalKey();
  int _seen = 0;

  @override
  void initState() {
    super.initState();
    _assistant.refreshLanguage();
  }

  @override
  void dispose() {
    // Not while the tree is being taken down, because it notifies.
    Future.microtask(_assistant.leave);
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  /// Brings a new message into view. A long answer is read from its top, where
  /// the nearest hospital is.
  void _showNewest(int count) {
    if (count == _seen) return;
    _seen = count;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      // Scrolled away, the newest message is not even built yet.
      _scroll.jumpTo(0);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final at = _newest.currentContext;
        if (!mounted || at == null || !at.mounted) return;
        final tall = (at.findRenderObject()! as RenderBox).size.height > _scroll.position.viewportDimension;
        // The list runs upwards, so 1 is the top edge.
        if (tall) Scrollable.ensureVisible(at, alignment: 1);
      });
      WidgetsBinding.instance.scheduleFrame();
    });
  }

  void _send([String? text]) {
    final message = text ?? _input.text;
    if (message.trim().isEmpty || _assistant.state != AssistantState.idle) return;
    FocusScope.of(context).unfocus();
    _input.clear();
    _assistant.send(message);
  }

  @override
  Widget build(BuildContext context) {
    final a = context.watch<AssistantProvider>();
    final messages = a.messages, state = a.state, fresh = messages.isEmpty;
    _showNewest(messages.length);
    final typing = MediaQuery.viewInsetsOf(context).bottom > 0;
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final language = a.language, texts = AssistantTexts(language);
    final choosing = a.chosenLanguage == null;
    final label = Semantics(
      liveRegion: true,
      child: Text(texts.searching, style: text.labelLarge?.copyWith(color: scheme.primary)),
    );
    final start = Column(
      children: [
        if (!typing) AssistantOrb(state: state, size: 92),
        const SizedBox(height: 6),
        Text(
          texts.title,
          textAlign: TextAlign.center,
          style: text.headlineSmall,
        ),
        const SizedBox(height: 4),
        Text(
          texts.help,
          textAlign: TextAlign.center,
          style: text.bodyLarge?.copyWith(color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 10),
        ProblemGrid(language: language, onPick: _send),
      ],
    );
    // Small, to leave the room to the conversation.
    final bar = Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      child: Glass(
        shape: const StadiumBorder(),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 4, 20, 4),
          child: Row(
            children: [
              AssistantOrb(state: state, size: 52),
              const SizedBox(width: 10),
              Expanded(
                child: state == AssistantState.idle
                    ? Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(onPressed: a.clear, icon: const Icon(Icons.grid_view_rounded), label: Text(texts.another)),
                      )
                    : label,
              ),
            ],
          ),
        ),
      ),
    );
    return AppPage(
      title: texts.page,
      actions: [
        if (!choosing)
          TextButton.icon(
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
            label: Text(language.label),
          ),
      ],
      body: choosing
          ? const SingleChildScrollView(padding: EdgeInsets.fromLTRB(20, 16, 20, 24), child: LanguagePicker())
          : Directionality(
              textDirection: language.rightToLeft ? TextDirection.rtl : TextDirection.ltr,
              child: Column(
                children: [
                  Expanded(
                    child: fresh
                        ? Center(
                            child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 16), child: start),
                          )
                        : Column(
                            children: [
                              if (!typing) bar,
                              Expanded(
                                // From the bottom up, so that the newest message is in view.
                                child: ListView.builder(
                                  controller: _scroll,
                                  reverse: true,
                                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                                  itemCount: messages.length,
                                  itemBuilder: (_, i) => KeyedSubtree(
                                    key: i == 0 ? _newest : ValueKey(messages.length - i),
                                    child: MessageBubble(
                                      message: messages[messages.length - 1 - i],
                                      onAction: i == 0 && state == AssistantState.idle ? a.act : null,
                                      onSuggestion: i == 0 && state == AssistantState.idle ? _send : null,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                  ),
                  if (a.emergency) Padding(padding: const EdgeInsets.fromLTRB(16, 4, 16, 4), child: EmergencyCalls(texts: texts)),
                  ListenableBuilder(
                    listenable: _input,
                    builder: (context, _) {
                      final typed = _input.text;
                      // Nothing to suggest once it is understood as typed.
                      final similar = SymptomGuide.read(typed, language)?.specialty != null ? const <String>[] : SymptomGuide.similar(typed, 4, language);
                      if (similar.isEmpty) return const SizedBox.shrink();
                      return SizedBox(
                        width: double.infinity,
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Row(
                            children: [
                              for (final p in similar)
                                Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: ActionChip(label: Text(p), onPressed: () => _send(p)),
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: Glass(
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
                            child: TextField(
                              controller: _input,
                              maxLength: 300,
                              minLines: 1,
                              maxLines: 3,
                              textInputAction: TextInputAction.send,
                              onSubmitted: (_) => _send(),
                              decoration: InputDecoration(
                                hintText: texts.typeHere,
                                counterText: '',
                                filled: false,
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                contentPadding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        SendButton(onPressed: state == AssistantState.idle ? _send : null),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
