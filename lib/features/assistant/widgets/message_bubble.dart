import 'package:material_ui/material_ui.dart';

import '../../../core/theme/worlds.dart';
import '../../../core/widgets/glass.dart';
import '../assistant_texts.dart';
import '../models/message_model.dart';
import 'hospital_card.dart';

/// One message, with whatever can be done about it below.
class MessageBubble extends StatelessWidget {
  const MessageBubble({super.key, required this.message, this.onAction, this.onSuggestion});
  final AssistantMessage message;

  /// Null once the conversation has moved on.
  final ValueChanged<MessageAction>? onAction;
  final ValueChanged<String>? onSuggestion;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final mine = message.fromUser, action = message.action;
    final front = message.emergency ? scheme.onErrorContainer : (mine ? scheme.onPrimary : scheme.onSurface);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
          child: Padding(
            padding: EdgeInsets.only(bottom: 12, left: mine ? 48 : 0, right: mine ? 0 : 24),
            child: Glass(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24).copyWith(bottomRight: mine ? const Radius.circular(6) : null, bottomLeft: mine ? null : const Radius.circular(6)),
              ),
              color: message.emergency ? scheme.errorContainer : null,
              gradient: mine ? LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: WorldStyle.of(context).hero) : null,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
                child: Text(message.text, style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: front, height: 1.45)),
              ),
            ),
          ),
        ),
        if (action != null && onAction != null)
          Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: FilledButton.icon(
                onPressed: () => onAction!(action),
                icon: Icon(action == MessageAction.retry ? Icons.refresh_rounded : Icons.my_location_rounded),
                label: Text(action == MessageAction.retry ? AssistantTexts(message.language).tryAgain : AssistantTexts(message.language).useLocation),
              ),
            ),
          ),
        if (message.suggestions.isNotEmpty && onSuggestion != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [for (final s in message.suggestions) ActionChip(label: Text(s), onPressed: () => onSuggestion!(s))],
            ),
          ),
        if (message.hospitals != null) HospitalList(result: message.hospitals!, texts: AssistantTexts(message.language)),
      ],
    );
  }
}

/// Stays in view for as long as the last complaint can be an emergency.
class EmergencyCalls extends StatelessWidget {
  const EmergencyCalls({super.key, required this.texts});
  final AssistantTexts texts;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        for (final (i, number) in const ['112', '108'].indexed) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(
            child: FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: scheme.error, foregroundColor: scheme.onError, minimumSize: const Size(64, 48)),
              onPressed: () => openOutside(context, callUri(number)),
              icon: const Icon(Icons.call_rounded),
              label: Text(texts.callNumber(number)),
            ),
          ),
        ],
      ],
    );
  }
}
