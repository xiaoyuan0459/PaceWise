# Developing PaceWise

[简体中文](development.zh-CN.md)

## Requirements

- Flutter 3.50.1 and Node.js 22+
- The Rust toolchain pinned in `rust-toolchain.toml`
- Android SDK 36, NDK 28.2.13676358, and a JDK for Android builds
- Visual Studio with the Desktop development with C++ workload and the Windows SDK for Windows builds

## Layout

- `app/lib/` contains the Flutter UI, navigation, and localizations.
- `app/rust/src/api/` contains the Rust bridge used by Flutter.
- `src-tauri/crates/` contains the application layer, data core, CLI, and MCP.

After changing a bridge API, run `flutter_rust_bridge_codegen generate` from `app/`. Workout details show measured samples and splits. Missing measurements stay empty. The online workout map loads on request.

## Development checks

```powershell
cd app
flutter pub get --enforce-lockfile
flutter gen-l10n
flutter analyze
flutter test
flutter run -d windows
```

Run `npm run preflight` from the repository root to check staged privacy, documentation, and the Flutter and Rust code. Rust workspace checks use `--workspace`. Use a separate `CARGO_TARGET_DIR` for each worktree.

GitHub CI checks documentation, Flutter, and the Rust core on Windows, Linux, and macOS. The [release workflow](../releases/README.md) builds the APK and Windows ZIP on version tags.

## Local builds

From `app/`, use `flutter build apk --debug` for an Android development build and `flutter build windows --release` for Windows. Enable Windows Developer Mode if Flutter needs permission to create plugin symlinks.

See the [release guide](../releases/README.md) for signing, packaging, and GitHub Releases.

## Data and privacy

Use isolated libraries and synthetic fixtures. Keep tokens, keys, account information, and real training libraries outside the checkout. Append database migrations so existing libraries can replay them. See the [architecture summary](../reference/architecture.md) and [repository rules](../../AGENTS.md).
