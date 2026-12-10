import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/palette.dart';
import 'package:pacebridge/app/theme.dart';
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
    final date = result.asData?.value.date;
    return Panel(
      header: PanelHeader(
        title: l10n.morningTitle,
        icon: Icons.wb_sunny_outlined,
        iconColor: AppTones.of(context).warning,
        trailing: date == null
            ? null
            : TonePill(
                label: date,
                color: AppTones.of(context).textSecondary,
                compact: true,
              ),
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
    final tones = AppTones.of(context);
    final load = data.load;
    final power = data.power;
    final (title, advice, actionColor, actionIcon) = switch (data.action) {
      MorningAction.insufficient => (
        l10n.morningInsufficient,
        l10n.morningInsufficientAdvice,
        tones.textMuted,
        Icons.hourglass_empty_rounded,
      ),
      MorningAction.easeOff => (
        l10n.morningEaseOff,
        l10n.morningEaseOffAdvice,
        tones.warning,
        Icons.self_improvement_rounded,
      ),
      MorningAction.checkWarmup => (
        l10n.morningWarmup,
        l10n.morningWarmupAdvice,
        tones.info,
        Icons.directions_walk_rounded,
      ),
      MorningAction.followPlan => (
        l10n.morningFollowPlan,
        l10n.morningFollowPlanAdvice,
        tones.positive,
        Icons.check_circle_outline_rounded,
      ),
      MorningAction.reviewCompleted => (
        l10n.morningDone,
        l10n.morningDoneAdvice,
        tones.accentInk,
        Icons.verified_outlined,
      ),
    };
    String minutes(double? value) => switch (value) {
      null => '--',
      0 => '0 min',
      _ => formatDuration((value * 60).round()),
    };
    final signals = [
      (
        l10n.morningSleep,
        data.sleep,
        minutes,
        Icons.bedtime_outlined,
        AppPalette.sleep(context),
      ),
      (
        l10n.morningAwake,
        data.awake,
        minutes,
        Icons.notifications_none_rounded,
        tones.warning,
      ),
      (
        l10n.morningHrv,
        data.hrv,
        (double? value) => value == null ? '--' : '${formatDecimal(value)} ms',
        Icons.monitor_heart_outlined,
        AppPalette.pace(context),
      ),
      (
        data.restingHrSource == 'sleep_rhr'
            ? l10n.morningSleepHr
            : l10n.morningRestingHr,
        data.restingHr,
        (double? value) => value == null ? '--' : '${formatDecimal(value)} bpm',
        Icons.favorite_outline_rounded,
        AppPalette.heartRate(context),
      ),
    ];
    String change(double? value) =>
        value == null ? '--' : '${value > 0 ? '+' : ''}${formatDecimal(value)}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Color.alphaBlend(
              actionColor.withValues(alpha: tones.isDark ? .18 : .10),
              tones.raised,
            ),
            borderRadius: BorderRadius.circular(AppRadius.control),
            border: Border.all(color: actionColor.withValues(alpha: .28)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ToneIconBadge(
                icon: actionIcon,
                color: actionColor,
                size: 38,
                iconSize: 20,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: actionColor == tones.textMuted
                            ? tones.textPrimary
                            : actionColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      advice,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: tones.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (data.shortSleep)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: TonePill(
              label: l10n.morningShortSleep,
              color: tones.warning,
              icon: Icons.warning_amber_rounded,
            ),
          ),
        if (data.latestSleepDate != null && data.latestSleepDate != data.date)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              l10n.morningLastSleep(data.latestSleepDate!),
              style: theme.textTheme.labelMedium?.copyWith(
                color: tones.textMuted,
              ),
            ),
          ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: tones.raised,
            borderRadius: BorderRadius.circular(AppRadius.control),
            border: Border.all(color: tones.hairline),
          ),
          child: RowList(
            children: [
              for (final signal in signals)
                _SignalTile(
                  label: signal.$1,
                  signal: signal.$2,
                  format: signal.$3,
                  icon: signal.$4,
                  color: signal.$5,
                ),
            ],
          ),
        ),
        if (load != null || power != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: tones.raised,
              borderRadius: BorderRadius.circular(AppRadius.control),
              border: Border.all(color: tones.hairline),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (load != null) ...[
                  Text(
                    l10n.morningLoadContext(
                      load.date,
                      formatDecimal(load.longTerm),
                      formatDecimal(load.shortTerm),
                      change(load.change7d),
                    ),
                    style: theme.textTheme.bodySmall,
                  ),
                  if (!load.fresh)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        l10n.morningStaleLoad,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: tones.warning,
                        ),
                      ),
                    ),
                  if (load.fresh && load.aboveUsual)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        l10n.morningElevatedLoad,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: tones.warning,
                        ),
                      ),
                    ),
                ],
                if (power != null) ...[
                  if (load != null) const SizedBox(height: 6),
                  Text(
                    l10n.morningPowerContext(
                      power.date,
                      formatDecimal(power.value),
                      change(power.change7d),
                      power.latestEffortDate ?? '--',
                    ),
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _SignalTile extends StatelessWidget {
  const _SignalTile({
    required this.label,
    required this.signal,
    required this.format,
    required this.icon,
    required this.color,
  });

  final String label;
  final MorningSignal signal;
  final String Function(double? value) format;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    final outside =
        signal.outsideUsualToday == true || signal.outsideUsualLastWeek == true;
    final subtext = [
      l10n.morningSignalHistory(
        format(signal.baseline),
        signal.baselineNights,
        format(signal.lastWeekMedian),
      ),
      if (signal.outsideUsualToday == true) l10n.morningOutsideToday,
      if (signal.outsideUsualLastWeek == true) l10n.morningOutsideWeek,
    ].join(' · ');

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          ToneIconBadge(
            icon: icon,
            color: color,
            size: 32,
            iconSize: 17,
            radius: 9,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtext,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: outside ? tones.warning : tones.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Text(
            format(signal.value),
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: outside ? tones.warning : tones.textPrimary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
