import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/palette.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/data/analytics.dart';
import 'package:pacebridge/data/format.dart';
import 'package:pacebridge/data/races.dart';
import 'package:pacebridge/features/races/race_card.dart';
import 'package:pacebridge/l10n/app_localizations.dart';
import 'package:pacebridge/src/rust/api/app.dart' as rust;
import 'package:pacebridge/widgets/charts.dart';
import 'package:pacebridge/widgets/ui.dart';

/// 赛事计划：没结束的排在前面，带倒计时；已经结束的放在下面，可以复盘。
class RacesPage extends ConsumerWidget {
  const RacesPage({this.embedded = false, super.key});

  final bool embedded;

  Future<void> _openForm(
    BuildContext context,
    WidgetRef ref, {
    RacePlan? existing,
  }) async {
    final notifier = ref.read(racePlansProvider.notifier);
    final result = await showModalBottomSheet<RacePlan>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => RaceFormSheet(existing: existing),
    );
    if (result == null || !context.mounted) return;
    await notifier.upsert(result);
    if (!context.mounted) return;
    _toast(context, AppLocalizations.of(context).raceSaved);
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    RacePlan race,
  ) async {
    final l10n = AppLocalizations.of(context);
    final notifier = ref.read(racePlansProvider.notifier);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.raceDeleteTitle),
        content: Text(l10n.raceDeleteBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await notifier.remove(race.id);
    if (!context.mounted) return;
    _toast(context, l10n.raceDeleted);
  }

  void _toast(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  List<Widget> _actions(BuildContext context, WidgetRef ref, RacePlan race) {
    final l10n = AppLocalizations.of(context);
    return [
      if (race.ended)
        TextButton.icon(
          onPressed: () => showDialog<void>(
            context: context,
            builder: (_) => RaceReviewDialog(race: race),
          ),
          icon: const Icon(Icons.rate_review_outlined, size: 16),
          label: Text(l10n.raceReview),
        ),
      TextButton.icon(
        onPressed: () => _openForm(context, ref, existing: race),
        icon: const Icon(Icons.edit_outlined, size: 16),
        label: Text(l10n.edit),
      ),
      IconButton(
        tooltip: l10n.delete,
        onPressed: () => _delete(context, ref, race),
        icon: const Icon(Icons.delete_outline, size: 18),
      ),
    ];
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final races = ref.watch(racePlansProvider);
    final gap = AppSpace.sectionOf(context);
    Widget add() => FilledButton.icon(
      onPressed: () => _openForm(context, ref),
      icon: const Icon(Icons.add, size: 18),
      label: Text(l10n.raceAdd),
    );
    Widget empty() => Center(
      child: SingleChildScrollView(
        child: EmptyState(
          title: l10n.raceEmpty,
          body: l10n.racesEntryNote,
          action: add(),
        ),
      ),
    );
    return PageScaffold(
      title: l10n.navRaces,
      embedded: embedded,
      actions: [
        IconButton(
          tooltip: l10n.raceAdd,
          icon: const Icon(Icons.add, size: 20),
          onPressed: () => _openForm(context, ref),
        ),
        const SizedBox(width: 4),
      ],
      body: races.when(
        data: (plans) {
          if (plans.isEmpty) return empty();
          final upcoming = plans.where((race) => !race.ended).toList();
          final ended = plans.where((race) => race.ended).toList();
          return PageBody(
            children: [
              _RaceSummaryPanel(races: plans),
              if (upcoming.isNotEmpty) SizedBox(height: gap),
              for (var index = 0; index < upcoming.length; index++) ...[
                if (index > 0) SizedBox(height: gap),
                StaggerIn(
                  index: index,
                  child: RaceCard(
                    race: upcoming[index],
                    actions: _actions(context, ref, upcoming[index]),
                  ),
                ),
              ],
              if (ended.isNotEmpty) ...[
                SizedBox(height: gap),
                Text(
                  l10n.raceEnded,
                  style: Theme.of(context).textTheme.titleSmall
                      ?.copyWith(color: AppTones.of(context).textSecondary),
                ),
                const SizedBox(height: AppSpace.item),
                for (var index = 0; index < ended.length; index++) ...[
                  if (index > 0) SizedBox(height: gap),
                  RaceCard(
                    race: ended[index],
                    actions: _actions(context, ref, ended[index]),
                  ),
                ],
              ],
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => empty(),
      ),
    );
  }
}

class _RaceSummaryPanel extends StatelessWidget {
  const _RaceSummaryPanel({required this.races});

  final List<RacePlan> races;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    final half = races.where(_isHalf).toList();
    final full = races.where(_isFull).toList();
    final results =
        races
            .where(
              (race) =>
                  race.resultSeconds != null && race.resultPaceSeconds != null,
            )
            .toList()
          ..sort((left, right) => left.date.compareTo(right.date));
    final recent = results.length > 5
        ? results.sublist(results.length - 5)
        : results;
    final bestHalf = _best(half);
    final bestFull = _best(full);
    return Panel(
      header: PanelHeader(title: l10n.raceSummaryTitle),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: StatTile(
                  label: l10n.racePredictionHalf,
                  value: '${half.length}',
                  figureStyle: theme.textTheme.titleLarge,
                ),
              ),
              Expanded(
                child: StatTile(
                  label: l10n.racePredictionMarathon,
                  value: '${full.length}',
                  figureStyle: theme.textTheme.titleLarge,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TwoColumn(
            left: _PbCard(title: l10n.racePbHalf, race: bestHalf),
            right: _PbCard(title: l10n.racePbFull, race: bestFull),
          ),
          const SizedBox(height: 16),
          Text(l10n.raceRecentResults, style: theme.textTheme.titleSmall),
          const SizedBox(height: 8),
          if (recent.isEmpty)
            Text(
              l10n.raceRecentResultsEmpty,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: tones.textSecondary,
              ),
            )
          else
            TrendLineChart(
              points: [
                for (final race in recent)
                  ChartPoint(
                    date: race.date,
                    value: race.resultPaceSeconds!.toDouble(),
                  ),
              ],
              smooth: true,
              height: 160,
              color: AppPalette.power(context),
              valueFormatter: formatPace,
              axisLabelFormatter: formatShortDate,
            ),
        ],
      ),
    );
  }

  bool _isHalf(RacePlan race) => (race.distanceKm - 21.0975).abs() <= .21;
  bool _isFull(RacePlan race) => (race.distanceKm - 42.195).abs() <= .42;

  RacePlan? _best(List<RacePlan> races) {
    final finished = races.where((race) => race.resultSeconds != null).toList()
      ..sort(
        (left, right) => left.resultSeconds!.compareTo(right.resultSeconds!),
      );
    return finished.isEmpty ? null : finished.first;
  }
}

class _PbCard extends StatelessWidget {
  const _PbCard({required this.title, required this.race});

  final String title;
  final RacePlan? race;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: tones.raised,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: tones.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: theme.textTheme.labelMedium?.copyWith(
              color: tones.textMuted,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            race?.resultLabel ?? '--',
            style: theme.textTheme.titleLarge?.copyWith(
              fontFeatures: const [FontFeature.tabularFigures()],
              color: race == null ? tones.textMuted : tones.accentInk,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            race == null
                ? l10n.racePbEmpty
                : '${race!.name} · ${formatPace(race!.resultPaceSeconds)}/km',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              color: tones.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

/// 新增 / 编辑赛事计划的底部表单。
class RaceFormSheet extends StatefulWidget {
  const RaceFormSheet({this.existing, super.key});

  final RacePlan? existing;

  @override
  State<RaceFormSheet> createState() => _RaceFormSheetState();
}

class _RaceFormSheetState extends State<RaceFormSheet> {
  final _nameController = TextEditingController();
  final _distanceController = TextEditingController();
  final _paceController = TextEditingController();
  final _resultController = TextEditingController();
  late DateTime _date;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _nameController.text = existing?.name ?? '';
    _distanceController.text = existing == null
        ? ''
        : _distanceText(existing.distanceKm);
    _paceController.text = existing?.targetPaceLabel ?? '';
    _resultController.text = existing?.resultSeconds == null
        ? ''
        : formatDuration(existing!.resultSeconds);
    _date = existing?.date ?? dateOnly(DateTime.now());
    for (final controller in [
      _nameController,
      _distanceController,
      _paceController,
      _resultController,
    ]) {
      controller.addListener(_refresh);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _distanceController.dispose();
    _paceController.dispose();
    _resultController.dispose();
    super.dispose();
  }

  void _refresh() => setState(() {});

  String _distanceText(double value) {
    if (value == value.roundToDouble()) return value.round().toString();
    return value.toString();
  }

  bool get _canSubmit {
    final name = _nameController.text.trim();
    final distance = double.tryParse(_distanceController.text.trim());
    final resultText = _resultController.text.trim();
    final resultOk = resultText.isEmpty || parseDuration(resultText) != null;
    return name.isNotEmpty &&
        name.length <= 30 &&
        distance != null &&
        distance >= .1 &&
        distance <= 100 &&
        parsePace(_paceController.text) != null &&
        resultOk;
  }

  Future<void> _pickDate() async {
    final today = dateOnly(DateTime.now());
    final initial = widget.existing?.date ?? _date;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: widget.existing?.date ?? today,
      lastDate: today.add(const Duration(days: 3650)),
    );
    if (picked != null) {
      setState(() => _date = dateOnly(picked));
    }
  }

  void _submit() {
    final name = _nameController.text.trim();
    final distance = double.parse(_distanceController.text.trim());
    final pace = parsePace(_paceController.text);
    final resultText = _resultController.text.trim();
    final result = resultText.isEmpty ? null : parseDuration(resultText);
    if (name.isEmpty ||
        distance < .1 ||
        distance > 100 ||
        pace == null ||
        (resultText.isNotEmpty && result == null)) {
      return;
    }
    final plan = RacePlan(
      id: widget.existing?.id ?? '${DateTime.now().microsecondsSinceEpoch}',
      name: name,
      date: _date,
      distanceKm: distance,
      targetPaceSeconds: pace,
      resultSeconds: result,
    );
    Navigator.of(context).pop(plan);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final distanceText = _distanceController.text.trim();
    final distanceValue = double.tryParse(distanceText);
    final distanceError =
        distanceText.isEmpty ||
            (distanceValue != null &&
                distanceValue >= .1 &&
                distanceValue <= 100)
        ? null
        : l10n.raceDistanceInvalid;
    final paceText = _paceController.text.trim();
    final paceError = paceText.isEmpty || parsePace(paceText) != null
        ? null
        : l10n.racePaceInvalid;
    final resultText = _resultController.text.trim();
    final resultError = resultText.isEmpty || parseDuration(resultText) != null
        ? null
        : l10n.raceResultInvalid;
    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Form(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          widget.existing == null
                              ? l10n.raceNewTitle
                              : l10n.raceEditTitle,
                          style: theme.textTheme.titleLarge,
                        ),
                      ),
                      IconButton(
                        tooltip: l10n.close,
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _nameController,
                    maxLength: 30,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: l10n.raceName,
                      hintText: l10n.raceNameHint,
                      counterText: '',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _distanceController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: l10n.raceDistance,
                      hintText: l10n.raceDistanceHint,
                      suffixText: 'km',
                      errorText: distanceError,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _paceController,
                    keyboardType: TextInputType.datetime,
                    textInputAction: TextInputAction.done,
                    decoration: InputDecoration(
                      labelText: l10n.raceTargetPace,
                      hintText: l10n.racePaceHint,
                      suffixText: '/km',
                      errorText: paceError,
                    ),
                    onSubmitted: (_) {
                      if (_canSubmit) _submit();
                    },
                  ),
                  if (widget.existing?.ended ?? false) ...[
                    const SizedBox(height: 12),
                    TextField(
                      controller: _resultController,
                      keyboardType: TextInputType.datetime,
                      decoration: InputDecoration(
                        labelText: l10n.raceResult,
                        hintText: l10n.raceResultHint,
                        errorText: resultError,
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: _pickDate,
                    child: InputDecorator(
                      decoration: const InputDecoration(),
                      child: Row(
                        children: [
                          Text(
                            l10n.raceDate,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            formatIsoDate(_date),
                            style: theme.textTheme.bodyLarge?.copyWith(
                              fontWeight: FontWeight.w600,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Icon(Icons.calendar_today_outlined, size: 18),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _canSubmit ? _submit : null,
                      child: Text(l10n.save),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 赛后复盘：目标配速 vs 比赛当天的实际配速。
class RaceReviewDialog extends ConsumerWidget {
  const RaceReviewDialog({required this.race, super.key});

  final RacePlan race;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final daysSince = dateOnly(DateTime.now()).difference(race.date).inDays;
    final windowDays = math.max(2, daysSince + 1);
    final pacePoints =
        ref
            .watch(metricTrendProvider((metric: 'pace', days: windowDays)))
            .asData
            ?.value ??
        const [];
    final distancePoints =
        ref
            .watch(metricTrendProvider((metric: 'distance', days: windowDays)))
            .asData
            ?.value ??
        const [];
    final actualPace = _valueOn(pacePoints, race.dateIso);
    final actualDistance = _valueOn(distancePoints, race.dateIso);

    return AlertDialog(
      title: Text(l10n.raceReviewTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(race.name, style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              MaterialLocalizations.of(context).formatMediumDate(race.date),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            _ReviewRow(
              label: l10n.raceReviewTargetPace,
              value: '${race.targetPaceLabel}/km',
            ),
            _ReviewRow(
              label: l10n.raceReviewActualPace,
              value: actualPace == null ? '--' : '${formatPace(actualPace)}/km',
            ),
            _ReviewRow(
              label: l10n.raceReviewActualDistance,
              value: actualDistance == null
                  ? '--'
                  : '${formatKilometers(actualDistance)} km',
            ),
            if (actualPace == null) ...[
              const SizedBox(height: 12),
              Text(
                l10n.raceReviewNoRecord,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ] else ...[
              const SizedBox(height: 12),
              Text(
                _comparison(l10n, race.targetPaceSeconds, actualPace),
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.close),
        ),
      ],
    );
  }

  double? _valueOn(List<rust.TrendPointDto> points, String date) {
    for (final point in points) {
      if (point.date == date) return point.value;
    }
    return null;
  }

  String _comparison(
    AppLocalizations l10n,
    int targetSeconds,
    double actualSeconds,
  ) {
    final diff = actualSeconds - targetSeconds;
    if (diff.abs() < .5) return l10n.raceReviewEven;
    final seconds = diff.abs().round().toString();
    return diff < 0
        ? l10n.raceReviewFaster(seconds)
        : l10n.raceReviewSlower(seconds);
  }
}

class _ReviewRow extends StatelessWidget {
  const _ReviewRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Text(
            value,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
