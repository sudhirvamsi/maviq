import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/worlds.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/common.dart';
import '../assistant_provider.dart';
import '../assistant_texts.dart';

/// Announces the hospital finder on Home.
class HospitalFeatureCard extends StatelessWidget {
  const HospitalFeatureCard({super.key, required this.onOpen});
  final void Function(BuildContext context) onOpen;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Builder(
      builder: (context) => AppCard(
        onTap: () => onOpen(context),
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: WorldStyle.create(World.health).hero),
        child: Row(
          children: [
            const DecoratedBox(
              decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white),
              child: RoundIcon('hospitals', size: 52),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(context.t('Hospital Finder'), style: text.titleMedium?.copyWith(color: Colors.white)),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
                        child: Text(
                          context.t('NEW'),
                          style: text.labelSmall?.copyWith(color: WorldStyle.create(World.health).primary, fontWeight: FontWeight.w800),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(AssistantTexts(context.select((AssistantProvider a) => a.language)).nearbyTitle, style: text.bodyMedium?.copyWith(color: Colors.white)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.arrow_forward_rounded, color: Colors.white),
          ],
        ),
      ),
    );
  }
}
