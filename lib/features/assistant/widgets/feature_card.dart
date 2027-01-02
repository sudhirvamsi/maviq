import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/worlds.dart';
import '../../../core/widgets/common.dart';
import '../assistant_provider.dart';
import '../assistant_texts.dart';
import 'finder_scene.dart';

/// Announces the hospital finder on Home.
class HospitalFeatureCard extends StatelessWidget {
  const HospitalFeatureCard({super.key, required this.onOpen});
  final void Function(BuildContext context) onOpen;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme, green = WorldStyle.create(World.health).primary;
    return Builder(
      builder: (context) => AppCard(
        onTap: () => onOpen(context),
        padding: EdgeInsets.zero,
        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFF3FCF8), Color(0xFFCFF0E0)]),
        // The street reaches into the round corners of the card.
        child: ClipRRect(
          borderRadius: BorderRadius.circular(WorldStyle.radius),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 14, 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(context.t('Hospital Finder'), style: text.titleLarge?.copyWith(color: const Color(0xFF12306B))),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(color: const Color(0xFFFFE3DA), borderRadius: BorderRadius.circular(10)),
                                child: Text(
                                  context.t('NEW'),
                                  style: text.labelSmall?.copyWith(color: const Color(0xFFB23A17), fontWeight: FontWeight.w800),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(AssistantTexts(context.select((AssistantProvider a) => a.language)).nearbyTitle, style: text.bodyMedium?.copyWith(color: const Color(0xFF3A4A66))),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: green,
                      child: const Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 22),
                    ),
                  ],
                ),
              ),
              const FinderScene(),
            ],
          ),
        ),
      ),
    );
  }
}
