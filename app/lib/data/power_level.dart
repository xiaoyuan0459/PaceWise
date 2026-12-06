import 'package:pacebridge/l10n/app_localizations.dart';

/// 跑力水平五档的分界值（VDOT 刻度）：不到 30 入门，30–40 基础，
/// 40–50 进阶，50–60 强健，60 以上精英。
///
/// 当前跑力统一用成绩跑力（没有成绩时退回心率跑力），分档只在这里定义一次。
const powerLevelCuts = <double>[30, 40, 50, 60];

/// 五段量表的显示范围，正好每段 10。
const powerScaleMin = 20.0;
const powerScaleMax = 70.0;

List<String> powerLevelLabels(AppLocalizations l10n) => [
  l10n.powerLevelBeginner,
  l10n.powerLevelBasic,
  l10n.powerLevelAdvanced,
  l10n.powerLevelStrong,
  l10n.powerLevelElite,
];

/// 落在第几档；没有数值时是 -1。
int powerLevelIndex(double? power) {
  if (power == null) return -1;
  for (var index = 0; index < powerLevelCuts.length; index++) {
    if (power < powerLevelCuts[index]) return index;
  }
  return powerLevelCuts.length;
}

String powerLevelLabel(AppLocalizations l10n, double? power) {
  final index = powerLevelIndex(power);
  return index < 0 ? '--' : powerLevelLabels(l10n)[index];
}
