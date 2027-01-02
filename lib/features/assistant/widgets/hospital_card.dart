import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/widgets/common.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/worlds.dart';
import '../assistant_texts.dart';
import '../screens/hospitals_screen.dart';
import '../services/hospital_service.dart';
import '../services/symptom_guide.dart';

/// Hands over to the phone's dialler or map app.
Future<void> openOutside(BuildContext context, Uri uri) async {
  var ok = false;
  try {
    ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (e) {
    debugPrint('Not opened: $e');
  }
  if (!ok && context.mounted) showSnack(context, context.t('No app on this phone can open this.'));
}

Uri callUri(String number) => Uri(scheme: 'tel', path: number.replaceAll(RegExp(r'[^0-9+]'), ''));

Uri placeUri(Hospital h) => Uri.parse('geo:0,0?q=${h.spot.lat},${h.spot.lng}(${Uri.encodeComponent(h.name.replaceAll(RegExp('[()]'), ' '))})');

Uri mapSearchUri(HospitalResult r) => Uri.parse('geo:${r.here.lat},${r.here.lng}?q=${Uri.encodeComponent('${r.urgent ? 'emergency ' : (r.specialty == null ? '' : '${r.specialty!.en} ')}hospital')}');

/// The best of one answer, with the way to all the others.
class HospitalList extends StatelessWidget {
  const HospitalList({super.key, required this.result, required this.texts});
  final HospitalResult result;
  final AssistantTexts texts;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant);
    final shown = result.emergency.length + result.government.length + result.matching.length + result.others.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (title, list) in [
          (texts.emergencyTitle, result.emergency),
          (texts.governmentTitle, result.government),
          (texts.matchingTitle, result.matching),
          (shown == result.others.length ? texts.nearbyTitle : texts.othersTitle, result.others),
        ])
          if (list.isNotEmpty) ...[
            SectionTitle(title),
            AppCard(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                children: [
                  for (final (i, h) in list.indexed) ...[if (i > 0) const Divider(height: 1, indent: 16, endIndent: 16), HospitalRow(hospital: h, kind: result.specialty, texts: texts)],
                ],
              ),
            ),
          ],
        if (result.all.length > shown) ...[
          FilledButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => WorldTheme(
                  world: World.health,
                  child: HospitalsScreen(result: result, texts: texts),
                ),
              ),
            ),
            icon: const Icon(Icons.format_list_bulleted_rounded),
            label: Text(texts.showAll(result.all.length, result.radius ~/ 1000), textAlign: TextAlign.center),
          ),
          const SizedBox(height: 10),
        ],
        OutlinedButton.icon(
          onPressed: () => openOutside(context, mapSearchUri(result)),
          icon: const Icon(Icons.map_outlined),
          label: Text(texts.ratings, textAlign: TextAlign.center),
        ),
        const SizedBox(height: 12),
        Text(texts.note, style: muted),
        const SizedBox(height: 16),
      ],
    );
  }
}

/// One hospital: what it is, how far, and round buttons to call and to go there.
class HospitalRow extends StatelessWidget {
  const HospitalRow({super.key, required this.hospital, required this.texts, this.kind});
  final Hospital hospital;
  final AssistantTexts texts;

  /// What the user needs. Named first when the hospital treats several things.
  final Specialty? kind;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context), scheme = theme.colorScheme, muted = theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant);
    final m = hospital.metres, phone = hospital.phone, treats = hospital.specialties;
    final distance = m < 1000 ? '${(m / 10).round() * 10} m' : '${(m / 1000).toStringAsFixed(1)} km';
    final fits = treats.contains(kind), care = fits ? kind : treats.firstOrNull;
    return LayoutBuilder(
      builder: (context, box) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
        child: Row(
          children: [
            if (box.maxWidth >= 320) ...[IconBadge(hospital.emergency ? Icons.emergency_rounded : hospital.government ? Icons.account_balance_rounded : Icons.local_hospital_rounded, size: 42), const SizedBox(width: 12)],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(hospital.name, maxLines: 3, overflow: TextOverflow.ellipsis, style: theme.textTheme.titleSmall),
                  const SizedBox(height: 3),
                  Text(
                    [
                      distance,
                      if (hospital.emergency) texts.emergencyWord,
                      if (hospital.government) texts.governmentWord,
                      if (fits) texts.matchingTitle else if (care != null && texts.language == ReplyLanguage.english) context.t('Lists {kind} care', {'kind': care.en}),
                    ].join(' · '),
                    style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600, color: fits || hospital.government || hospital.emergency ? scheme.primary : scheme.onSurfaceVariant),
                  ),
                  if (hospital.address != null) Text(hospital.address!, maxLines: 2, overflow: TextOverflow.ellipsis, style: muted),
                ],
              ),
            ),
            if (phone != null) IconButton(tooltip: texts.call, color: scheme.primary, onPressed: () => openOutside(context, callUri(phone)), icon: const Icon(Icons.call_rounded)),
            IconButton(tooltip: texts.map, color: scheme.primary, onPressed: () => openOutside(context, placeUri(hospital)), icon: const Icon(Icons.directions_rounded)),
          ],
        ),
      ),
    );
  }
}
