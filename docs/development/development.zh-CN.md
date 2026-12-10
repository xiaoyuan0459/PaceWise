# 开发 PaceWise

[English](development.md)

## 环境

- Flutter 3.50.1 和 Node.js 22+
- Rust 版本由仓库的 `rust-toolchain.toml` 固定
- Android 构建使用 Android SDK 36、NDK 28.2.13676358 和 JDK
- Windows 构建使用 Visual Studio 的 C++ 桌面开发工具和 Windows SDK

## 代码入口

- `app/lib/` 是 Flutter 界面、导航和双语文案。
- `app/rust/src/api/` 是 Flutter 与内核的桥接接口。
- `src-tauri/crates/` 包含 Rust 应用层、数据内核、CLI 和 MCP。

修改桥接接口后，在 `app/` 运行 `flutter_rust_bridge_codegen generate`。训练详情按实测采样和分段呈现，缺测保留为空。在线轨迹底图由界面操作触发。

## 开发与验证

```powershell
cd app
flutter pub get --enforce-lockfile
flutter gen-l10n
flutter analyze
flutter test
flutter run -d windows
```

在仓库根目录运行 `npm run preflight` 检查暂存区隐私、文档、双端代码与测试。Rust 命令使用 `--workspace` 检查完整工作区。多棵工作树使用独立的 `CARGO_TARGET_DIR`。

GitHub CI 在主分支和 PR 上验证文档、Flutter 以及 Windows、Linux 和 macOS 的 Rust 内核。APK 和 Windows ZIP 由[发布工作流](../releases/README.md)在版本标签上构建。

## 本地构建

在 `app/` 执行 `flutter build apk --debug` 生成 Android 开发包，或执行 `flutter build windows --release` 构建 Windows Release。Windows 如需创建插件符号链接，请开启系统开发者模式。

本地签名、打包和 GitHub Releases 的步骤见[发布流程](../releases/README.md)。

## 数据与隐私

测试使用隔离库和虚构记录。令牌、私钥、账号信息和真实训练库保留在工作区之外。数据库迁移只能追加，已发布的迁移保持可重放。更多数据约定见[架构说明](../reference/architecture.zh-CN.md)和[仓库规则](../../AGENTS.md)。
