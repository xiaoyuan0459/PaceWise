import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/widgets/ui.dart';

/// 主模块 Hub：顶部标题栏下方是固定子标签，正文用 AnimatedIndexedStack 保留每个
/// 标签的页面状态和滚动位置。
class HubPage extends StatefulWidget {
  const HubPage({
    required this.title,
    required this.labels,
    required this.children,
    this.actions = const [],
    this.belowTabs,
    this.initialIndex = 0,
    super.key,
  });

  final String title;
  final List<String> labels;
  final List<Widget> children;
  final List<Widget> actions;
  final Widget? belowTabs;
  final int initialIndex;

  @override
  State<HubPage> createState() => _HubPageState();
}

class _HubPageState extends State<HubPage> with TickerProviderStateMixin {
  late TabController _controller;
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialIndex.clamp(0, widget.labels.length - 1);
    _currentIndex = initial;
    _controller = TabController(
      length: widget.labels.length,
      initialIndex: initial,
      vsync: this,
      animationDuration: Duration.zero,
    )..addListener(_onTabChanged);
  }

  void _onTabChanged() {
    if (!mounted || _controller.index == _currentIndex) return;
    setState(() => _currentIndex = _controller.index);
    unawaited(HapticFeedback.selectionClick());
  }

  @override
  void didUpdateWidget(covariant HubPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.labels.length != widget.labels.length) {
      _disposeController();
      final initial = widget.initialIndex.clamp(0, widget.labels.length - 1);
      _currentIndex = initial;
      _controller = TabController(
        length: widget.labels.length,
        initialIndex: initial,
        vsync: this,
        animationDuration: Duration.zero,
      )..addListener(_onTabChanged);
    } else if (oldWidget.initialIndex != widget.initialIndex) {
      final target = widget.initialIndex.clamp(0, widget.labels.length - 1);
      _controller.index = target;
      _currentIndex = target;
    }
  }

  void _disposeController() {
    _controller.dispose();
  }

  @override
  void dispose() {
    _disposeController();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tones = AppTones.of(context);
    return PageScaffold(
      title: widget.title,
      actions: widget.actions,
      headerBottom: Material(
        color: tones.card,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AppBreakpoints.maxContent,
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final theme = Theme.of(context);
                    final scaler = MediaQuery.textScalerOf(context);
                    final scrollable =
                        constraints.maxWidth >= 640 || scaler.scale(14) > 17;
                    final height =
                        AppSpace.touchTarget +
                        (scaler.scale(14) - 14).clamp(0, 48);
                    return TabBar(
                      controller: _controller,
                      isScrollable: scrollable,
                      tabAlignment: scrollable
                          ? TabAlignment.start
                          : TabAlignment.fill,
                      padding: EdgeInsets.symmetric(
                        horizontal: AppSpace.pageOf(context),
                      ),
                      dividerColor: tones.hairline,
                      indicatorColor: tones.accentInk,
                      indicatorWeight: 2,
                      indicatorSize: TabBarIndicatorSize.label,
                      labelPadding: EdgeInsets.symmetric(
                        horizontal: scrollable ? AppSpace.card : 4,
                      ),
                      labelColor: tones.accentInk,
                      unselectedLabelColor: tones.textSecondary,
                      labelStyle: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                      unselectedLabelStyle: theme.textTheme.labelLarge,
                      tabs: [
                        for (final label in widget.labels)
                          Tab(text: label, height: height),
                      ],
                    );
                  },
                ),
              ),
            ),
            if (widget.belowTabs != null) widget.belowTabs!,
          ],
        ),
      ),
      body: AnimatedIndexedStack(
        index: _currentIndex,
        children: widget.children,
      ),
    );
  }
}
