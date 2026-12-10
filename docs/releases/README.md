# PaceWise 发布流程

公开安装包下载入口在 [GitHub Releases](https://github.com/xiaoyuan0459/PaceWise/releases)。

## 触发发布

1. 更新 `app/pubspec.yaml` 的版本。发布号和仓库版本检查保持一致，Android 构建号递增。
2. 在 `docs/releases/<版本>/` 写 `zh.md` 和 `en.md` 更新说明。
3. 运行 `npm run preflight`，将改动合入 `main`，等待主分支 CI 通过。
4. 推送同名版本标签，例如 `v0.1.0`。标签提交应位于 `main` 的历史中。

GitHub Actions 在标签上自动执行 CI，并行构建 Android APK 和 Windows x64 便携 ZIP。验证和两个构建全部通过后，工作流创建 Release 草稿、上传产物和 `SHA256SUMS`，再发布。构建失败后可重跑该标签的工作流。

如果修复了工作流本身，在 Actions 里从 `main` 手动运行 **PaceWise release**，填写原版本标签。工作流会构建和验证该标签指向的源代码。

## 安装包

| 包 | 内容 |
|---|---|
| `PaceWise-v<版本>-android.apk` | Android 10+ 签名 APK，含 ARM64 与 x86-64 |
| `PaceWise-v<版本>-windows-x64.zip` | Windows 10/11 x64 便携包，含运行库和本地 MCP |
| `SHA256SUMS` | 两个包的 SHA-256 |

Windows 下载后完整解压，打开 `PaceWise/pacebridge.exe`。网页授权使用系统的 WebView2 Runtime。Windows 程序以未签名的便携包分发。

## Android 发布签名

GitHub Actions 使用 `PACEWISE_ANDROID_KEYSTORE_BASE64` 和 `PACEWISE_ANDROID_KEYSTORE_PASSWORD`。密钥为 PKCS#12 格式，别名为 `pacewise-release`。后续版本使用同一签名，以支持覆盖升级。

本地签名构建时，在构建进程提供 `PACEWISE_ANDROID_KEYSTORE` 和 `PACEWISE_ANDROID_KEYSTORE_PASSWORD`，然后在 `app/` 执行 `flutter build apk --release --target-platform android-arm64,android-x64`。发布工作流会验证 APK 签名。密钥与密钥密码放在仓库之外。

## 本地打 Windows 包

```powershell
cd app
flutter build windows --release
cd ..
cargo build --manifest-path src-tauri/Cargo.toml -p zeppbridge-mcp --release --locked
./scripts/release/package-flutter-windows.ps1 -Tag v0.1.0 -OutputDirectory .prepared-release
```
