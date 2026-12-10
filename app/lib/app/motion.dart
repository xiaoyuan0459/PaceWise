import 'package:flutter/widgets.dart';

/// 全应用只有这一条缓动曲线和这几档时长。
///
/// 只动颜色、透明度和位移；不动宽高和位置，那些在性能弱的设备上会卡。
abstract final class AppMotion {
  static const Cubic curve = Cubic(.22, 1, .36, 1);

  /// 悬停、按下、开关。
  static const Duration fast = Duration(milliseconds: 150);

  /// 菜单、弹层、标签切换。
  static const Duration base = Duration(milliseconds: 220);

  /// 页面和列表行的入场。
  static const Duration enter = Duration(milliseconds: 300);

  /// 图表描线和数字滚动。
  static const Duration chart = Duration(milliseconds: 450);

  /// 内容局部切换和数字/状态变化过渡。
  static const Duration switchContent = Duration(milliseconds: 240);

  /// 列表逐行入场时每行错开的时间。
  static const Duration stagger = Duration(milliseconds: 40);

  /// 逐行入场最多错开这么多行，再往下的行直接出现。
  static const int maxStaggered = 8;

  /// 按下时缩到 0.98。
  static const double pressScale = .98;

  /// 入场时上浮 8px。
  static const double rise = 8;

  /// 系统开了「减少动效」时直接跳到结果。
  static bool enabled(BuildContext context) =>
      !MediaQuery.disableAnimationsOf(context);

  /// 开启减少动效时返回 [Duration.zero]，避免动画阻塞或掉帧。
  static Duration resolve(BuildContext context, Duration base) =>
      enabled(context) ? base : Duration.zero;
}
