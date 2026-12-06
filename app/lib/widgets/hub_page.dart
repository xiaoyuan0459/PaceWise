import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/widgets/ui.dart';

/// 主模块 Hub：顶部标题栏下方是固定子标签，正文用 IndexedStack 保留每个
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

class _HubPageState extends State<HubPage> with SingleTickerProviderStateMixin {
  late TabController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TabController(
      length: widget.labels.length,
      initialIndex: widget.initialIndex.clamp(0, widget.labels.length - 1),
      vsync: this,
    )..addListener(_onTabChanged);
  }

  void _onTabChanged() {
    if (mounted) setState(() {});
  }

  @override
  void didUpdateWidget(covariant HubPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.labels.length != widget.labels.length) {
      _disposeController();
      _controller = TabController(
        length: widget.labels.length,
        initialIndex: widget.initialIndex.clamp(0, widget.labels.length - 1),
        vsync: this,
      )..addListener(_onTabChanged);
    } else if (oldWidget.initialIndex != widget.initialIndex) {
      _controller.index = widget.initialIndex.clamp(
        0,
        widget.labels.length - 1,
      );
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
        color: tones.page,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: tones.hairline)),
              ),
              child: TabBar(
                controller: _controller,
                isScrollable: true,
                dividerColor: Colors.transparent,
                indicatorColor: tones.accent,
                indicatorSize: TabBarIndicatorSize.label,
                indicatorWeight: 2,
                labelPadding: const EdgeInsets.symmetric(horizontal: 16),
                labelColor: tones.textPrimary,
                unselectedLabelColor: tones.textSecondary,
                tabs: [for (final label in widget.labels) Tab(text: label)],
              ),
            ),
            if (widget.belowTabs != null) widget.belowTabs!,
          ],
        ),
      ),
      body: IndexedStack(index: _controller.index, children: widget.children),
    );
  }
}
