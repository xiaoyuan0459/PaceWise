# PaceWise

**Turn Zepp / Amazfit training data into a personal training panel you can read — and send a plan back to your watch.**

Current version: **0.1.0** (early release; features and UI are still being refined).

PaceWise is a fork of [ZeppBridge](https://github.com/lingcang728/ZeppBridge). The Rust core has been merged with upstream **3.3.0**, while the desktop UI is now **Flutter** instead of the upstream Tauri/Vue app — one codebase for Android and Windows.

> This is an independent project, not an official Zepp product. Use it only with accounts and data you are entitled to access. Partner material, app credentials and real health data are never committed to this repository.

## What it does

### Data access

- **Official Zepp authorization** via browser OAuth; tokens go to the OS credential store.
- **Advanced data**: sign in with a Zepp email / phone number and password inside the app to read HRV, stress, SpO2 and other metrics the official API does not expose. Sync uses advanced data as the primary channel and official authorization as a supplement.
- **Sync range**: defaults to the last year; choose 1 / 2 / 3 / 5 / 10 years in settings and backfill history on demand. Later syncs are incremental.
- **Import an existing library**: pick an existing ZeppBridge data directory and copy it into PaceWise's own data directory without touching the source.

### Training analysis

- Overview: current running power, distance, average pace, training load, recovery and training trend.
- Compare: 30 / 90 / 180-day windows with five metrics and previous-period deltas.
- Performance: performance power, 5K / 10K / half-marathon / marathon predictions, personal records, training pace zones, cadence and stride.
- Workout detail: split pace / heart-rate trends, heart-rate zones, running form, stable power segments and a GPS map that only loads after explicit confirmation.
- Training quality: an explainable score and suggestions based on completion, pacing stability, heart-rate target, load/recovery and your feedback.

### Training plans

- Edit workouts by week with warm-up, main set, intervals and cool-down steps.
- Publish the whole plan to a Zepp watch in rolling 7-day windows.
- **Clear the cloud plan**: remove every plan ZeppBridge sent from today onward; plans from other sources (such as RQrun) are not affected.
- **Plan review**: completion, volume, average quality and day-by-day results for the last 28 days, with adjustments for the next block.

### Local AI (MCP)

- Ships `zeppbridge-mcp` for Claude Desktop, Codex and other MCP clients.
- Permissions are intentionally simple: read date range, data-category checkboxes, allow AI to write journal data, allow AI to publish training plans.
- Generate and save the configuration under **Settings → Local AI (MCP)**.

### Server integrations

- The bundled ZeppBridge core can serve read-only records to **SparkyFitness** through its CLI/Docker server. SparkyFitness exposes the integration as an experimental feature from v1.13.0. See the [connection guide](docs/guides/sparkyfitness.md).

### Desktop

- Window size/position memory, close to tray, tray menu, and a 6-hour background incremental sync while running.
- Wide layout with an extended sidebar and a workout list/detail master-detail view; Esc / Alt+← to go back.
- Data maintenance: import an existing ZeppBridge library, open the data folder, clear local data.

## Platforms

| Platform | Status |
|---|---|
| Android 10+ | Debug APK builds; basic pages and sync have been tested on a physical device |
| Windows 10+ x64 | Code is in place; building requires Windows Developer Mode (Flutter plugins need symlinks) |

iOS, macOS and Linux desktop are out of scope for now.

## Build and test

Rust core:

```powershell
cd src-tauri
cargo fmt --all -- --check
cargo clippy --workspace --all-targets -- -D warnings
cargo test --workspace --locked
```

Flutter app:

```powershell
cd app
flutter pub get
flutter gen-l10n
flutter analyze
flutter test
flutter build apk --debug
```

Windows:

```powershell
cd app
flutter build windows --release
```

Before the first Windows build, enable **Developer Mode** under **Settings → System → For developers**; without it Flutter cannot create the symlinks plugins need.

MCP binary:

```powershell
cd src-tauri
cargo build -p zeppbridge-mcp --release
```

The app looks for `zeppbridge-mcp.exe` next to its executable, then in `src-tauri/target/release` and `src-tauri/target/debug`.

## Data and privacy

- Health data stays in a local SQLite database; raw health data is not uploaded by default.
- Zepp official tokens and the advanced-data App Token live in the OS credential store, never in logs or exports.
- AI / MCP read only the data range the user explicitly grants; writing and plan publishing each have their own switch.
- The advanced-data login clears WebView cookies and cache when it finishes.

## Relationship to upstream

- The core, official/advanced sync, normalization and training-plan publishing come from ZeppBridge.
- This fork keeps the Flutter app, the training-analysis materialized tables and storage optimizations, and removes the upstream Tauri/Vue desktop layer.
- The database schema is merged at **v59**; libraries from upstream v55 and older PaceWise builds migrate automatically.
- PaceWise uses its own version line; it is currently 0.1.0.

## Documentation

- [Development](docs/development/development.md)
- [Architecture](docs/reference/architecture.md)
- [CLI and MCP](docs/reference/cli-and-mcp.md)
- [Repository rules](AGENTS.md)

## License

[MIT](LICENSE). See [NOTICE](NOTICE) for upstream copyright and third-party licenses.
