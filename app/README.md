# PaceWise Flutter

Android 和 Windows 应用共用 Flutter UI，通过 Flutter Rust Bridge 访问本地训练库。运行和构建命令见[项目说明](../README.zh-CN.md)。

## 设计系统

- `lib/app/tokens.dart` 定义亮暗色、间距、圆角和断点。`lib/app/theme.dart` 将这些值应用到独立的 `material_ui` 包。
- 手机使用底栏，中等宽度使用窄侧栏，大窗口使用带标签的侧栏。训练记录根据内容区域的宽度决定是否同时显示详情。
- 「设置 → 外观」保存浅色、深色或系统主题。支持系统取色时可以单独启用设备强调色。图表的配速、心率和训练负荷沿用各自的语义色。
- 可交互趋势图支持触控、指针和键盘。获得焦点后，方向键逐个查看数据点，Home 和 End 跳到起止点。屏幕阅读器可通过调节操作浏览当前读数。

## Widget Preview

在本目录运行 `flutter widget-preview start`，打开 PaceWise 分组查看中文深色手机和英文浅色宽屏样式。预览使用虚构数据并复用正式组件，可以在浏览器中运行。训练库和 Zepp 同步由原生应用承载。
