import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/l10n.dart';
import '../../core/theme/motion.dart';
import '../../core/theme/worlds.dart';
import '../../core/widgets/adaptive.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/form_kit.dart';
import '../../core/widgets/motion_widgets.dart';
import 'calculation.dart';
import 'calculation_provider.dart';

/// What a calculator produced. The first result entry is the headline.
class CalcOutput {
  const CalcOutput({required this.inputs, required this.result, this.note});
  final Map<String, String> inputs, result;
  final String? note;
}

class CalculatorSpec {
  const CalculatorSpec({required this.type, required this.title, required this.fields, required this.compute});
  final String type, title;
  final List<Widget> Function(BuildContext, FormCtrl) fields;

  /// Returns the output, or throws [CalcError] with a message for the user.
  final CalcOutput Function(BuildContext, FormCtrl) compute;
}

class CalcError implements Exception {
  const CalcError(this.message);
  final String message;
}

class CalculatorScreen extends StatefulWidget {
  const CalculatorScreen({super.key, required this.spec});
  final CalculatorSpec spec;
  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen> {
  final _form = FormCtrl();
  final _key = GlobalKey<FormState>();
  final _resultKey = GlobalKey();
  CalcOutput? _output;
  String? _error;

  @override
  void initState() {
    super.initState();
    _form.addListener(_clearResult);
  }

  @override
  void dispose() {
    _form.dispose();
    super.dispose();
  }

  /// A result never stays on screen next to inputs it does not belong to.
  void _clearResult() {
    if (_output != null || _error != null) {
      setState(() {
        _output = null;
        _error = null;
      });
    }
  }

  Future<void> _calculate() async {
    FocusManager.instance.primaryFocus?.unfocus();
    if (!_key.currentState!.validate()) return;
    final history = context.read<CalculationProvider>();
    try {
      final out = widget.spec.compute(context, _form);
      HapticFeedback.lightImpact();
      setState(() {
        _output = out;
        _error = null;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final c = _resultKey.currentContext;
        if (c != null) Scrollable.ensureVisible(c, duration: Motion.of(c, Motion.medium), curve: Motion.curve, alignment: 0.3);
      });
      await history.record(Calculation(type: widget.spec.type, inputs: out.inputs, result: out.result, createdAt: DateTime.now()));
    } on CalcError catch (e) {
      setState(() {
        _output = null;
        _error = e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) => AppPage(
    title: context.t(widget.spec.title),
    actions: [
      IconButton(
        tooltip: context.t('History'),
        icon: const Icon(Icons.history_rounded),
        onPressed: () => Navigator.push(
          context,
          RevealRoute<void>(
            world: World.calc,
            builder: (_) => CalculationHistoryScreen(type: widget.spec.type, title: widget.spec.title),
          ),
        ),
      ),
    ],
    body: Form(
      key: _key,
      onChanged: _clearResult,
      autovalidateMode: AutovalidateMode.onUnfocus,
      child: TabletopList(
        headlineLast: true,
        headline: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 18),
            if (_error != null) NoticeCard(_error!, icon: Icons.error_outline_rounded),
            if (_output != null)
              Entrance(
                key: ObjectKey(_output),
                child: ResultCard(key: _resultKey, output: _output!),
              ),
          ],
        ),
        children: [
          ListenableBuilder(
            listenable: _form,
            builder: (context, _) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: widget.spec.fields(context, _form)),
          ),
          FilledButton(onPressed: _calculate, child: Text(context.t('Calculate'))),
        ],
      ),
    ),
  );
}

class ResultCard extends StatelessWidget {
  const ResultCard({super.key, required this.output});
  final CalcOutput output;

  @override
  Widget build(BuildContext context) {
    final entries = output.result.entries.toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HeroCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(context.t(entries.first.key)),
              PopIn(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(entries.first.value, style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w600)),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (entries.length > 1) AppCard(child: Column(children: [for (final e in entries.skip(1)) InfoRow(context.t(e.key), e.value)])),
        if (output.note != null) NoticeCard(output.note!),
      ],
    );
  }
}

class CalculationHistoryScreen extends StatelessWidget {
  const CalculationHistoryScreen({super.key, required this.type, required this.title});
  final String type, title;

  @override
  Widget build(BuildContext context) {
    final p = context.watch<CalculationProvider>();
    final list = p.of(type);
    final text = Theme.of(context).textTheme;
    return AppPage(
      title: context.t('History'),
      actions: [
        if (list.isNotEmpty)
          IconButton(
            tooltip: context.t('Clear history'),
            icon: const Icon(Icons.delete_sweep_outlined),
            onPressed: () => confirmDelete(context, '${context.t(title)} – ${context.t('History')}', () => p.clear(type)),
          ),
      ],
      body: LoadGate(
        providers: [p],
        builder: (context) => list.isEmpty
            ? EmptyState(icon: Icons.history_rounded, title: context.t('No calculations yet'), message: context.t('Your results are saved here automatically.'))
            : ListView.builder(
                padding: pagePadding,
                itemCount: list.length,
                itemBuilder: (_, i) {
                  final c = list[i];
                  return Entrance(
                    key: ValueKey(c.id),
                    index: i,
                    child: AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(child: Text(context.l10n.dateTime(c.createdAt), style: text.labelMedium)),
                              IconButton(visualDensity: VisualDensity.compact, tooltip: context.t('Delete'), icon: const Icon(Icons.close_rounded, size: 18), onPressed: () => p.remove(c.id!)),
                            ],
                          ),
                          for (final e in c.inputs.entries) InfoRow(context.t(e.key), e.value),
                          const Divider(),
                          for (final (j, e) in c.result.entries.indexed) InfoRow(context.t(e.key), e.value, strong: j == 0),
                        ],
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}
