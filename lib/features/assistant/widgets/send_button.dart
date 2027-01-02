import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/worlds.dart';

class SendButton extends StatelessWidget {
  const SendButton({super.key, required this.onPressed});

  /// Null while the assistant is busy.
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = WorldStyle.of(context).hero;
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: colors),
        boxShadow: [BoxShadow(color: colors.last.withValues(alpha: 0.35), blurRadius: 18, offset: const Offset(0, 6))],
      ),
      child: IconButton(
        tooltip: context.t('Send'),
        style: IconButton.styleFrom(fixedSize: const Size.square(58), foregroundColor: Colors.white, disabledForegroundColor: Colors.white70),
        onPressed: onPressed == null
            ? null
            : () {
                HapticFeedback.lightImpact();
                onPressed!();
              },
        icon: const Icon(Icons.send_rounded, size: 26),
      ),
    );
  }
}
