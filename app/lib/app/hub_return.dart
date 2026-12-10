import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

/// 页面里跳到另一个主导航页面：记下来处，返回键会回到这里。
///
/// 底部导航和侧栏的切换不经过这里，它们直接用 `context.go`。
void openHub(BuildContext context, String location) {
  final router = GoRouter.of(context);
  HubReturn.push(
    router.routerDelegate.currentConfiguration.uri.toString(),
    location,
  );
  context.go(location);
}

/// 跨主导航跳转时记下出发页面，返回键按原路回去。
///
/// 底部导航和侧栏是「换一个栏目」，不记录；页面里的入口（查看对比、
/// 某一周的训练记录、让 AI 生成课表……）是「去办一件事」，办完应该
/// 回到来处，而不是把返回键变成退出应用。
class HubReturn {
  HubReturn._();

  static final List<String> _origins = <String>[];

  /// 从 [origin] 去另一个主导航页面之前调用。目标就是出发页时不记录；
  /// 来处和上一个来处是同一个栏目时也不重复记录，避免返回键在两个
  /// 栏目之间来回。
  static void push(String origin, String target) {
    if (_sameHub(origin, target)) return;
    if (_origins.isNotEmpty && _sameHub(_origins.last, origin)) return;
    _origins.add(origin);
  }

  /// 取出最近一次的出发页面；没有记录时返回 null。
  static String? pop() => _origins.isEmpty ? null : _origins.removeLast();

  /// 用户主动切换栏目后，之前的来处不再有意义。
  static void clear() => _origins.clear();

  /// 只比较主导航那一段，子标签和查询参数不算。
  static bool _sameHub(String a, String b) {
    String hub(String location) {
      final path = Uri.parse(location).path;
      final slash = path.indexOf('/', 1);
      return slash < 0 ? path : path.substring(0, slash);
    }

    return hub(a) == hub(b);
  }
}
