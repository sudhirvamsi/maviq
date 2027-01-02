import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/common.dart';
import '../../home/tool_widgets.dart';
import '../services/language_packs.dart';
import '../services/symptom_guide.dart';

/// Pictures to tap, for people who find it hard to type or spell.
class ProblemGrid extends StatelessWidget {
  const ProblemGrid({super.key, required this.language, required this.onPick});
  final ReplyLanguage language;
  final ValueChanged<String> onPick;

  /// What picture [i] says, and sends.
  static String problem(int i, ReplyLanguage l) => languagePacks[l]?.problems[i] ?? (l == ReplyLanguage.telugu ? problems[i].$3 : problems[i].$2);

  /// The same picture in another language. Other text is left as it is.
  static String translate(String text, ReplyLanguage from, ReplyLanguage to) {
    for (var i = 0; i < problems.length; i++) {
      if (problem(i, from) == text) return problem(i, to);
    }
    return text;
  }

  /// Picture, English and Telugu. The others are in [LanguagePack.problems].
  static const problems = [
    (Icons.emergency_rounded, 'Emergency hospital', 'ఎమర్జెన్సీ హాస్పిటల్'),
    (Icons.account_balance_rounded, 'Government hospital', 'ప్రభుత్వ ఆసుపత్రి'),
    (Icons.local_hospital_rounded, 'All hospitals', 'అన్ని హాస్పిటల్స్'),
    (Icons.thermostat_rounded, 'Fever', 'జ్వరం'),
    (Icons.psychology_rounded, 'Headache', 'తలనొప్పి'),
    (Icons.favorite_rounded, 'Chest pain', 'గుండె నొప్పి'),
    (Icons.lunch_dining_rounded, 'Stomach pain', 'కడుపు నొప్పి'),
    (Icons.directions_walk_rounded, 'Leg pain', 'కాలు నొప్పి'),
    (Icons.airline_seat_recline_normal_rounded, 'Back pain', 'నడుము నొప్పి'),
    (Icons.back_hand_rounded, 'Hand pain', 'చేయి నొప్పి'),
    (Icons.visibility_rounded, 'Eye pain', 'కంటి నొప్పి'),
    (Icons.sentiment_very_satisfied_rounded, 'Tooth pain', 'పంటి నొప్పి'),
    (Icons.hearing_rounded, 'Ear pain', 'చెవి నొప్పి'),
    (Icons.sick_rounded, 'Cough', 'దగ్గు'),
    (Icons.healing_rounded, 'Injury', 'దెబ్బ తగిలింది'),
    (Icons.water_drop_rounded, 'Kidney pain', 'కిడ్నీ నొప్పి'),
    (Icons.face_rounded, 'Skin itching', 'చర్మం దురద'),
    (Icons.pregnant_woman_rounded, 'Pregnancy', 'గర్భిణి'),
    (Icons.child_care_rounded, "Children's hospital", 'పిల్లల హాస్పిటల్'),
  ];

  @override
  Widget build(BuildContext context) => FlowGrid(
    minWidth: 100,
    children: [
      for (final (i, (icon, _, _)) in problems.indexed)
        AppCard(
          padding: const EdgeInsets.fromLTRB(6, 14, 6, 12),
          onTap: () => onPick(problem(i, language)),
          child: Column(
            children: [
              IconBadge(icon, size: 48),
              const SizedBox(height: 8),
              Text(problem(i, language), textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleSmall),
            ],
          ),
        ),
    ],
  );
}
