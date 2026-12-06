import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/data/format.dart';
import 'package:pacebridge/data/morning_guidance.dart';
import 'package:pacebridge/l10n/app_localizations.dart';
import 'package:pacebridge/widgets/ui.dart';

class MorningGuidancePanel extends ConsumerStatefulWidget {
  const MorningGuidancePanel({super.key});

  @override
  ConsumerState<MorningGuidancePanel> createState() =>
      _MorningGuidancePanelState();
}

class _MorningGuidancePanelState extends ConsumerState<MorningGuidancePanel> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () {
        final date = ref.read(morningGuidanceProvider).asData?.value.date;
        if (date != formatIsoDate(DateTime.now())) {
          ref.invalidate(morningGuidanceProvider);
        }
      },
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final result = ref.watch(morningGuidanceProvider);
    return Panel(
      header: PanelHeader(
        title: l10n.morningTitle,
        subtitle: result.asData?.value.date,
      ),
      child: result.when(
        loading: () => const Center(
          child: SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
        error: (_, _) => Row(
          children: [
            Expanded(child: Text(l10n.morningUnavailable)),
            TextButton(
              onPressed: () => ref.invalidate(morningGuidanceProvider),
              child: Text(l10n.retry),
            ),
          ],
        ),
        data: (data) => _MorningGuidanceBody(data: data),
      ),
    );
  }
}

class _MorningGuidanceBody extends StatelessWidget {
  const _MorningGuidanceBody({required this.data});

  final MorningGuidance data;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final load = data.load;
    final power = data.power;
    final (title, advice) = switch (data.action) {
      MorningAction.insufficient => (
        l10n.morningInsufficient,
        l10n.morningInsufficientAdvice,
      ),
      MorningAction.easeOff => (l10n.morningEaseOff, l10n.morningEaseOffAdvice),
      MorningAction.checkWarmup => (
        l10n.morningWarmup,
        l10n.morningWarmupAdvice,
      ),
      MorningAction.followPlan => (
        l10n.morningFollowPlan,
        l10n.morningFollowPlanAdvice,
      ),
      MorningAction.reviewCompleted => (
        l10n.morningDone,
        l10n.morningDoneAdvice,
      ),
    };
    String minutes(double? value) => switch (value) {
      null => '--',
      0 => '0 min',
      _ => formatDuration((value * 60).round()),
    };
    final signals = [
      (l10n.morningSleep, data.sleep, minutes),
      (l10n.morningAwake, data.awake, minutes),
      (
        l10n.morningHrv,
        data.hrv,
        (double? value) => value == null ? '--' : '${formatDecimal(value)} ms',
      ),
      (
        data.restingHrSource == 'sleep_rhr'
            ? l10n.morningSleepHr
            : l10n.morningRestingHr,
        data.restingHr,
        (double? value) => value == null ? '--' : '${formatDecimal(value)} bpm',
      ),
    ];
    String change(double? value) =>
        value == null ? '--' : '${value > 0 ? '+' : ''}${formatDecimal(value)}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: theme.textTheme.titleMedium),
        const SizedBox(height: 4),
        Text(advice),
        if (data.shortSleep)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(l10n.morningShortSleep),
          ),
        if (data.latestSleepDate != null && data.latestSleepDate != data.date)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(l10n.morningLastSleep(data.latestSleepDate!)),
          ),
        const Divider(height: 20),
        for (final (label, signal, unit) in signals)
          ListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            title: Text(label),
            subtitle: Text(
              [
                l10n.morningSignalHistory(
                  unit(signal.baseline),
                  signal.baselineNights,
                  unit(signal.lastWeekMedian),
                ),
                if (signal.outsideUsualToday == true) l10n.morningOutsideToday,
                if (signal.outsideUsualLastWeek == true)
                  l10n.morningOutsideWeek,
              ].join(' · '),
            ),
            trailing: Text(unit(signal.value)),
          ),
        if (load != null) ...[
          const Divider(height: 20),
          Text(
            l10n.morningLoadContext(
              load.date,
              formatDecimal(load.longTerm),
              formatDecimal(load.shortTerm),
              change(load.change7d),
            ),
          ),
          if (!load.fresh) Text(l10n.morningStaleLoad),
          if (load.fresh && load.aboveUsual) Text(l10n.morningElevatedLoad),
        ],
        if (power != null) ...[
          const SizedBox(height: 8),
          Text(
            l10n.morningPowerContext(
              power.date,
              formatDecimal(power.value),
              change(power.change7d),
              power.latestEffortDate ?? '--',
            ),
          ),
        ],
      ],
    );
  }
}
