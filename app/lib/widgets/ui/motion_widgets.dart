import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/motion.dart';

/// 保留各子页面状态与滚动位置的动画标签容器。
///
/// 非激活页面保持 [Offstage] 与关闭 [TickerMode]，行为与 [IndexedStack] 一致，
/// 切换激活页时仅在重绘边界内做轻量的淡入与水平滑入。
class AnimatedIndexedStack extends StatefulWidget {
  const AnimatedIndexedStack({
    required this.index,
    required this.children,
    this.duration = AppMotion.switchContent,
    this.slideOffset = 14,
    super.key,
  });

  final int index;
  final List<Widget> children;
  final Duration duration;
  final double slideOffset;

  @override
  State<AnimatedIndexedStack> createState() => _AnimatedIndexedStackState();
}

class _AnimatedIndexedStackState extends State<AnimatedIndexedStack>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
    value: 1,
  );
  double _direction = 1;

  @override
  void didUpdateWidget(covariant AnimatedIndexedStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.duration != widget.duration) {
      _controller.duration = widget.duration;
    }
    if (oldWidget.index != widget.index) {
      _direction = widget.index >= oldWidget.index ? 1 : -1;
      if (AppMotion.enabled(context)) {
        _controller.forward(from: 0);
      } else {
        _controller.value = 1;
      }
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!AppMotion.enabled(context) && _controller.isAnimating) {
      _controller.stop();
      _controller.value = 1;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _wrapSlot(int slotIndex, Widget child) {
    final active = slotIndex == widget.index;
    return Offstage(
      offstage: !active,
      child: TickerMode(
        enabled: active,
        child: RepaintBoundary(
          child: AnimatedBuilder(
            animation: _controller,
            child: child,
            builder: (context, builtChild) {
              final animate =
                  active && _controller.value < 1 && AppMotion.enabled(context);
              final t = animate
                  ? AppMotion.curve.transform(_controller.value)
                  : 1.0;
              return Transform.translate(
                offset: animate
                    ? Offset(widget.slideOffset * _direction * (1 - t), 0)
                    : Offset.zero,
                child: Opacity(opacity: t.clamp(0.0, 1.0), child: builtChild),
              );
            },
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        for (var i = 0; i < widget.children.length; i++)
          _wrapSlot(i, widget.children[i]),
      ],
    );
  }
}

/// 同步按钮图标：同步进行中平滑旋转，停止或关闭动效时保持静止或降级指示器。
class AnimatedSyncIcon extends StatefulWidget {
  const AnimatedSyncIcon({
    required this.syncing,
    this.size = 20,
    this.color,
    super.key,
  });

  final bool syncing;
  final double size;
  final Color? color;

  @override
  State<AnimatedSyncIcon> createState() => _AnimatedSyncIconState();
}

class _AnimatedSyncIconState extends State<AnimatedSyncIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  void _syncTicker() {
    final shouldSpin = widget.syncing && AppMotion.enabled(context);
    if (shouldSpin) {
      if (!_controller.isAnimating) {
        unawaited(_controller.repeat());
      }
      return;
    }
    if (_controller.isAnimating) {
      _controller.stop();
    }
    _controller.reset();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncTicker();
  }

  @override
  void didUpdateWidget(covariant AnimatedSyncIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.syncing != widget.syncing) {
      _syncTicker();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.syncing && !AppMotion.enabled(context)) {
      return SizedBox(
        width: widget.size,
        height: widget.size,
        child: const CircularProgressIndicator(value: 0.72, strokeWidth: 2),
      );
    }
    return RotationTransition(
      turns: _controller,
      child: Icon(Icons.sync_rounded, size: widget.size, color: widget.color),
    );
  }
}

/// 视图或指标口径切换时的轻量过渡容器。
class AnimatedContentSwap extends StatelessWidget {
  const AnimatedContentSwap({
    required this.child,
    this.duration = AppMotion.switchContent,
    super.key,
  });

  final Widget child;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: AnimatedSwitcher(
        duration: AppMotion.resolve(context, duration),
        switchInCurve: AppMotion.curve,
        switchOutCurve: AppMotion.curve,
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.04),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        ),
        child: child,
      ),
    );
  }
}
