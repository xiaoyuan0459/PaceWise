import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// 并排的几栏等高：先按各自的自然高度排一遍，再统一到最高的那一栏。
///
/// 不用 [IntrinsicHeight]，因为它要求子组件支持固有尺寸，图表里的
/// [LayoutBuilder] 做不到。高度没有上限时（放在滚动区里）也能用。
class EqualHeightRow extends MultiChildRenderObjectWidget {
  const EqualHeightRow({
    required super.children,
    required this.gap,
    required this.flexes,
    super.key,
  });

  /// 栏之间的间距。
  final double gap;

  /// 每一栏按几份分宽度，和 [Flexible.flex] 一样。
  final List<int> flexes;

  @override
  // ignore: library_private_types_in_public_api
  RenderObject createRenderObject(BuildContext context) {
    return _RenderEqualHeightRow(gap, flexes);
  }

  @override
  // ignore: library_private_types_in_public_api
  void updateRenderObject(
    BuildContext context,
    covariant RenderObject renderObject,
  ) {
    (renderObject as _RenderEqualHeightRow)
      ..gap = gap
      ..flexes = flexes;
  }
}

class _RowParentData extends ContainerBoxParentData<RenderBox> {}

class _RenderEqualHeightRow extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _RowParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _RowParentData> {
  _RenderEqualHeightRow(this._gap, this._flexes);

  double _gap;
  List<int> _flexes;

  set gap(double value) {
    if (value == _gap) return;
    _gap = value;
    markNeedsLayout();
  }

  set flexes(List<int> value) {
    if (value == _flexes) return;
    _flexes = value;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _RowParentData) {
      child.parentData = _RowParentData();
    }
  }

  @override
  void performLayout() {
    final count = childCount;
    if (count == 0) {
      size = constraints.smallest;
      return;
    }
    final totalFlex = List.generate(
      count,
      (index) => _flexes[index % _flexes.length],
    ).fold<int>(0, (sum, value) => sum + value);
    final available = math.max(constraints.maxWidth - _gap * (count - 1), 0.0);
    final widths = [
      for (var index = 0; index < count; index++)
        available * _flexes[index % _flexes.length] / totalFlex,
    ];

    var child = firstChild;
    var index = 0;
    var tallest = 0.0;
    while (child != null) {
      final width = widths[index];
      final height = ChildLayoutHelper.layoutChild(
        child,
        BoxConstraints(minWidth: width, maxWidth: width),
      ).height;
      tallest = math.max(tallest, height);
      index++;
      child = childAfter(child);
    }

    child = firstChild;
    index = 0;
    var x = 0.0;
    while (child != null) {
      final width = widths[index];
      // 只给最小高度、不给上限。紧约束会让这一栏变成独立的布局边界，
      // 之后里面的内容变了高度，外层就收不到重排的通知。
      ChildLayoutHelper.layoutChild(
        child,
        BoxConstraints(minWidth: width, maxWidth: width, minHeight: tallest),
      );
      (child.parentData as _RowParentData).offset = Offset(x, 0);
      x += width + _gap;
      index++;
      child = childAfter(child);
    }
    size = Size(
      constraints.maxWidth.isFinite ? constraints.maxWidth : x - _gap,
      constraints.constrainHeight(tallest),
    );
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    return defaultHitTestChildren(result, position: position);
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    defaultPaint(context, offset);
  }
}
