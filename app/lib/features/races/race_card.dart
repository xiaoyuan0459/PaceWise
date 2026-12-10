import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/palette.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/data/analytics.dart';
import 'package:pacebridge/data/format.dart';
import 'package:pacebridge/data/races.dart';
import 'package:pacebridge/l10n/app_localizations.dart';
import 'package:pacebridge/src/rust/api/app.dart' as rust;
import 'package:pacebridge/widgets/charts.dart';
import 'package:pacebridge/widgets/ui.dart';

/// 把内核的配速区间换成标尺上的段；字母是 Daniels 的固定记号。
List<PaceZoneMark> paceZoneMarks(List<rust.TrainingPaceZoneDto> zones) => [
  for (final zone in zones)
    PaceZoneMark(
      letter: switch (zone.key) {
        'easy' => 'E',
        'marathon' => 'M',
        'threshold' => 'T',
        'anaerobic' => 'A',
        'interval' => 'I',
        _ => 'R',
      },
      fastSec: zone.fastSecKm.toDouble(),
      slowSec: zone.slowSecKm.toDouble(),
    ),
];

/// 一场赛事：名字和日期、目标配速、倒计时刻度，目标配速落在配速标尺上。
///
/// 概览和赛事页共用。已经结束的比赛不画倒计时。
class RaceCard extends ConsumerWidget {
  const RaceCard({required this.race, this.actions, super.key});

  final RacePlan race;

  /// 编辑、复盘、删除这些操作，右对齐放在最下面。
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tones = AppTones.of(context);
    final material = MaterialLocalizations.of(context);
    final ended = race.ended;
    final status = ended
        ? l10n.raceEnded
        : race.daysLeft == 0
        ? l10n.raceToday
        : l10n.raceDaysLeft(race.daysLeft);
    final statusColor = ended
        ? tones.textMuted
        : race.daysLeft <= 14
        ? tones.accentInk
        : tones.info;
    final zones =
        ref.watch(trainingZonesProvider).asData?.value?.zones ?? const [];
    final marks = zones.isEmpty || ended
        ? const <PaceZoneMark>[]
        : paceZoneMarks(zones);
    return Panel(
      header: PanelHeader(
        title: race.name,
        subtitle:
            '${material.formatMediumDate(race.date)} · ${formatRaceDistance(race.distanceKm)} km',
        icon: Icons.flag_outlined,
        iconColor: ended ? tones.textMuted : tones.accentInk,
        trailing: TonePill(label: status, color: statusColor, compact: true),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: BentoTile(
                  label: l10n.raceTargetPace,
                  value: race.targetPaceLabel,
                  unit: '/km',
                  icon: Icons.speed_rounded,
                  color: AppPalette.pace(context),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: BentoTile(
                  label: l10n.raceDistance,
                  value: formatRaceDistance(race.distanceKm),
                  unit: 'km',
                  icon: Icons.route_rounded,
                  color: AppPalette.distance(context),
                ),
              ),
            ],
          ),
          if (!ended) ...[
            const SizedBox(height: 16),
            DayTicks(remaining: race.daysLeft),
          ],
          if (marks.isNotEmpty) ...[
            const SizedBox(height: 16),
            PaceRuler(
              zones: marks,
              markerSec: race.targetPaceSeconds.toDouble(),
            ),
          ],
          if (actions != null && actions!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 8,
              runSpacing: 4,
              children: actions!,
            ),
          ],
        ],
      ),
    );
  }
}
