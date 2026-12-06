# Capability maturity (v3.3)

[简体中文](capability-maturity.zh-CN.md)

> How far each capability is wired through core / desktop / CLI / MCP / local
> REST, whether the task scope (MCP `--scope task`) governs it, which platforms
> it has been verified on, and its known limits. The "verified" column lists
> only what has actually been run, never what is inferred.

## At a glance

| Capability | core | Desktop | CLI | MCP | Local REST | Task scope |
|---|---|---|---|---|---|---|
| Advanced data sync / history backfill | ✓ | ✓ manual, automatic, 180 days after first connect | ✓ `sync` | ✓ `sync_now` (runs the CLI sync) | — | refused |
| Official open-platform authorization and pulls | ✓ | ✓ authorization relayed through Cloudflare | ✓ pulls and refresh with desktop-issued credentials: `sync`, `sleep-history`, `workout-details` | `sync_now` via CLI | — | n/a |
| Imports (GPX with track segments, FIT with individual sessions and strength sets, Strava bundle, Apple Health; unstrap backup in the Beta lab) | ✓ | ✓ | ✗ | — | — | n/a |
| Local reprocessing | ✓ | ✓ automatic at startup by revision, manual in Settings | ✓ `reprocess` | — | — | n/a |
| Data export (JSON / CSV / segmented GPX / FIT with strength sets; "take everything with you"; unstrap zip in the Beta lab) | ✓ | ✓ | ✓ `export` (JSON / CSV / GPX / FIT) | ✓ `export_data` (JSON, at most 366 days) | — | refused |
| Send to AI (single `.md` task bundle) | ✓ | ✓ | ✗ | shares the task definition for task scope | — | it is the source |
| Read-only queries: workouts / metrics / sleep / food / life events / data health / baselines | ✓ | ✓ per page | `status` gives an overview only | ✓ 16 tools | partial: `/health`, `/workouts/{id}/series` | MCP only |
| Journal writes: injuries, life events, races, shoes, workout feelings, workout type | ✓ | ✓ read/write | ✓ `shoes`, `races`, `set-type`, `hide`, `restore` | ✓ six write tools, each recorded under Recent AI changes and undoable | — | refused |
| Backup, verify, queued restore | ✓ | ✓ | ✗ | — | — | n/a |
| Training plan drafting / sending to the watch | ✓ | ✓ paste the AI reply, template library, auxiliary warmup / strength reference, save as / replace, saved plans, week view, per-day tuning | ✗ | ✓ drafting; publishing needs "Let AI publish training plans directly" | — | refused |
| Race planning / PB tracking | ✓ | ✓ race CRUD, review, finish times, PB cards, recent-five trend | ✗ | — | — | — |
| Post-workout rating | ✓ | ✓ overview card, plan archive | ✗ | ✓ read in `get_training_plan` (`recentFeedback`); written with `annotate_workout` | — | refused |
| Running analysis and charts | ✓ | ✓ Flutter Runner / Analysis / Training hubs, primary-navigation tab and scroll retention, sync-failure banner and retry, disconnected-Zepp guidance, race-adjustment strategies and pending-validation state, unavailable-percentile and advanced-prediction states, six-month power chart / list toggle, PB best / second-best, persistent runner summary, workout filters / search / collapsible months, empty-state connect / sync guidance, load-failure retry, comparison, split pace / heart-rate trends, eight running technique metrics with workout comparison, sleep summary, lactate threshold | ✗ | — | — | — |
| Running split intensity and taper reference | ✓ | ✓ outdoor pace zones, split TRIMP and threshold-relative heart rate, outdoor and treadmill pace stability, flat long-run decoupling, volume-based taper scenarios | ✗ | — | — | — |
| Fatigue load and recovery | ✓ | ✓ long- and short-term TRIMP on the same scale, gaps when load is unknown, recovery referenced to individual sleep HRV and resting heart rate. Daily guidance combines overnight observations with load and running power through yesterday | ✗ | — | — | — |
| AI workout reviews / weekly summaries / 7-day analysis | — | ✓ structured training prompts, granular data scopes, intensity and durability evidence, lookback and training goal, local cache, favorites, expand / week jump, automatic triggers, shortcut entries, retry / regenerate. Weekly summaries use one completed calendar week for training, recovery and plan execution | ✗ | — | — | — |
| Training quality score / plan review | ✓ | ✓ Flutter workout detail and 28-day plan review. The review distinguishes completed, partial, missed and unverified sessions, with volume measured as a mean of per-session completion ratios | ✗ | — | — | — |
| Coach notes (AI memory) | ✓ | ✓ edit / delete / export Markdown; included in the AI handoff `.md` | ✗ | ✓ `propose_coach_note` (takes effect at once, undoable under Recent AI changes) | — | refused |
| Bedtime journal and wake-up mood (same entries as the Zepp App) | ✓ pulled in full on sync; entries made here stay on this computer | ✓ morning check-in on Overview, "last night" in Question of the day, bedtime factors on the Sleep page, edit a night from the sleep list | ✗ | ✓ read in `get_sleep_detail` (`bedtimeJournal`) | — | left out |
| Account ownership (one account per library) | ✓ | ✓ | ✓ checked before sync | — | — | n/a |

Legend: ✓ wired; ✗ not wired, use the desktop app; — not done by design.

## Task scope (MCP `--scope task`)

This applies only to an MCP server started with `--scope task` (the desktop app
adds it when **Only shared tasks** is on). The default `full-readonly` scope is
not narrowed by task switches, and the local REST API does not look at tasks at
all. The rules are in the "Access scope" section of
[Command line and MCP](cli-and-mcp.md); this table only lists how each tool is
handled:

| Tool | Inside task scope |
|---|---|
| `list_workouts`, `get_workout_insight`, `get_workout_detail` | Only granted workouts; excluded fields never leave (`get_workout_detail` also drops what could be derived back, such as heart-rate zones and stride); insight baselines are recomputed over the granted set |
| `get_workout_series` | Never returns precise tracks; for a workout where the task excluded any field, per-point series are refused entirely |
| `get_metric_series`, `get_metric_records`, `list_sleep_sessions`, `get_sleep_detail` | Clipped to the granted date window; excluded metrics are refused and excluded fields omitted; metrics that fit no category are refused |
| `get_food_data` | Daily intake totals only (counted as body data), no individual food entries |
| `list_available_metrics`, `list_life_events`, `get_data_health`, `get_baselines` | Whole-library views, refused entirely |
| `get_training_context`, `get_athlete_profile`, `get_training_plan`, `draft_training_plan`, `publish_training_plan`, `propose_coach_note` | Cross-category, cross-date or training-plan ledger, refused entirely |
| Write and action tools (`save_*`, `annotate_workout`, `set_workout_type`, `sync_now`, `export_data`) | Refused entirely |

A task with no workouts selected ("the last N days") has a window that ends
today; export and MCP compute it with the same function
(`ai_tasks::coverage::task_window`).

## Platforms

| Platform | Verified as far as |
|---|---|
| Windows 10 / 11 | Daily use on the maintainer's own account; CI checks and the full test suite |
| macOS (Apple Silicon) | CI on `macos-latest`: format, check, Clippy and all tests pass, and the dmg / app.tar.gz build. The maintainer has no Mac; real-machine behaviour relies on contributors' reports |
| Linux (x86_64) | CI verifies builds and tests. Releases provide deb / rpm / AppImage / Flatpak, and the Docker image has an offline self-check. Arch x86_64 can install `zeppbridge-git` from the AUR. Rendering, sign-in, sync and data display were verified on an Arch/Wayland desktop. See the [Linux guide](../guides/linux.md) |

Only real hardware can settle these, and they have not been checked
systematically: frosted glass in the macOS / Linux WebViews; dragging a file
into an AI chat under Wayland (the drag plugin uses X11 on Linux); "Show in
Explorer" should read "Finder" on macOS and "File Manager" on Linux. Windows MSI
rejects prerelease versions such as `3.0.0-beta.N`, and the CI Windows packaging
job builds NSIS and MSI together, so it only succeeds with a plain version such
as `3.0.0`.

## Known limits

- **Official open platform**: stress, SpO₂, menstrual data, scales and AFib
  have to be requested separately from Zepp; long date ranges are silently
  truncated, so pulls are chunked to ≤90 days; official hourly steps are
  incomplete, so the Advanced data channel's per-minute data stays primary.
  Details in [official API facts](official-api-facts.md).
- **Switching accounts**: one `data` folder holds one account. **Start fresh
  with another account** in Settings moves the current `data` folder aside to
  `data-before-<time>`. When both channels are on with different accounts, the
  desktop logs the official supplementary sync error and the CLI reports it
  under the official channel.
- **Official workout details**: when one is permanently unavailable it is set
  aside and retried later.
- **Self-update**: silent. The app checks on launch and downloads a new version
  in the background (signature-checked); a ring around the top-left logo shows
  progress and glows once it is ready, and nothing is replaced until the user
  clicks **Update**, which first waits for any sync or backfill to finish. The
  installer build updates through NSIS (passive), the portable build swaps its
  own exe in place, Apple-silicon macOS replaces the `.app`. Linux is left to
  the package manager or a manual download. The portable path needs each release to carry the
  `windows-x86_64-portable` package (`scripts/release/package-portable.ps1`).
- **Upgrades**: one-way; there is no going back. Returning to 2.x only works
  from the pre-upgrade snapshot, and that snapshot is deleted automatically once
  the library is confirmed intact.
