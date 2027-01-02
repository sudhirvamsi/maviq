import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/common.dart';
import '../assistant_texts.dart';
import '../services/hospital_service.dart';
import '../services/similar.dart';
import '../widgets/hospital_card.dart';

enum _Show { all, emergency, government, kind }

/// Every hospital around the user, nearest first.
class HospitalsScreen extends StatefulWidget {
  const HospitalsScreen({super.key, required this.result, required this.texts});
  final HospitalResult result;
  final AssistantTexts texts;
  @override
  State<HospitalsScreen> createState() => _HospitalsScreenState();
}

class _HospitalsScreenState extends State<HospitalsScreen> {
  _Show _show = _Show.all;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final texts = widget.texts, r = widget.result, kind = r.specialty, query = _query.trim().toLowerCase();
    bool fits(Hospital h, _Show s) => switch (s) {
      _Show.all => true,
      _Show.emergency => h.emergency,
      _Show.government => h.government,
      _Show.kind => h.specialties.contains(kind),
    };
    String count(String label, _Show s) => '$label (${r.all.where((h) => fits(h, s)).length})';
    final shown = r.all.where((h) => fits(h, _show)).toList();
    var list = query.isEmpty ? shown : shown.where((h) => '${h.about} ${h.address ?? ''}'.toLowerCase().contains(query)).toList();
    final misspelt = list.isEmpty && query.isNotEmpty;
    if (misspelt) list = shown.where((h) => Similar.contains('${h.about} ${h.address ?? ''}', query)).toList();
    return AppPage(
      title: '${texts.nearbyTitle} · ${r.radius ~/ 1000} km',
      body: Directionality(
        textDirection: texts.language.rightToLeft ? TextDirection.rtl : TextDirection.ltr,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: SearchField(hint: texts.search, onChanged: (v) => setState(() => _query = v)),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Align(
                alignment: Alignment.centerLeft,
                child: FilterChips<_Show>(
                  options: {
                    _Show.all: count(texts.all, _Show.all),
                    _Show.emergency: count(texts.emergencyWord, _Show.emergency),
                    _Show.government: count(texts.governmentWord, _Show.government),
                    if (kind != null) _Show.kind: count(texts.matchingTitle, _Show.kind),
                  },
                  value: _show,
                  onChanged: (v) => setState(() => _show = v),
                ),
              ),
            ),
            if (misspelt && list.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(texts.similar, style: Theme.of(context).textTheme.labelLarge),
                ),
              ),
            Expanded(
              child: list.isEmpty
                  ? EmptyState(icon: Icons.search_off_rounded, title: texts.none)
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                      itemCount: list.length,
                      itemBuilder: (_, i) => AppCard(
                        padding: EdgeInsets.zero,
                        margin: const EdgeInsets.only(bottom: 10),
                        child: HospitalRow(hospital: list[i], kind: kind, texts: texts),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
