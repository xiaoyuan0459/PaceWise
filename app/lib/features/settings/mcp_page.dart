import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/palette.dart';
import 'package:pacebridge/data/core.dart';
import 'package:pacebridge/l10n/app_localizations.dart';
import 'package:pacebridge/src/rust/api/app.dart' as rust;

class McpSettingsPage extends ConsumerStatefulWidget {
  const McpSettingsPage({super.key});

  @override
  ConsumerState<McpSettingsPage> createState() => _McpSettingsPageState();
}

class _McpSettingsPageState extends ConsumerState<McpSettingsPage> {
  bool _loading = true;
  bool _saving = false;
  int? _readDays;
  final _categories = <String, bool>{
    'workouts': true,
    'heartRate': true,
    'cadence': true,
    'sleep': true,
    'recovery': true,
    'training': true,
    'body': true,
    'route': true,
    'journal': true,
  };
  bool _allowWrites = false;
  bool _allowPublish = false;
  String? _binaryPath;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    try {
      final raw = rust.mcpPolicyJson();
      final json = jsonDecode(raw);
      if (json is Map) {
        _readDays = json['readDays'] as int?;
        for (final key in _categories.keys) {
          _categories[key] = json[key] as bool? ?? true;
        }
        _allowWrites = json['allowWrites'] as bool? ?? false;
        _allowPublish = json['allowPublish'] as bool? ?? false;
      }
    } catch (_) {}
    _binaryPath = _findBinary();
    if (mounted) setState(() => _loading = false);
  }

  String? _findBinary() {
    final name = Platform.isWindows ? 'zeppbridge-mcp.exe' : 'zeppbridge-mcp';
    final exeDir = File(Platform.resolvedExecutable).parent;
    final nextToApp = File('${exeDir.path}${Platform.pathSeparator}$name');
    if (nextToApp.existsSync()) return nextToApp.path;
    // 开发环境：从 app/ 或仓库根目录往 src-tauri/target 找。
    var dir = Directory.current;
    for (var i = 0; i < 4; i++) {
      for (final profile in ['release', 'debug']) {
        final candidate = File(
          '${dir.path}${Platform.pathSeparator}src-tauri'
          '${Platform.pathSeparator}target${Platform.pathSeparator}$profile'
          '${Platform.pathSeparator}$name',
        );
        if (candidate.existsSync()) return candidate.path;
      }
      final parent = dir.parent;
      if (parent.path == dir.path) break;
      dir = parent;
    }
    return null;
  }

  Map<String, dynamic> get _policy => {
    'readDays': _readDays,
    'workouts': _categories['workouts'],
    'heartRate': _categories['heartRate'],
    'cadence': _categories['cadence'],
    'sleep': _categories['sleep'],
    'recovery': _categories['recovery'],
    'training': _categories['training'],
    'body': _categories['body'],
    'route': _categories['route'],
    'journal': _categories['journal'],
    'allowWrites': _allowWrites,
    'allowPublish': _allowPublish,
  };

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    setState(() => _saving = true);
    try {
      rust.setMcpPolicyJson(json: jsonEncode(_policy));
      _toast(l10n.mcpSaved);
    } catch (error) {
      _toast('$error');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String _configJson(String dataDir) {
    final binary = _binaryPath ?? 'zeppbridge-mcp.exe';
    return const JsonEncoder.withIndent('  ').convert({
      'mcpServers': {
        'pacewise': {
          'command': binary,
          'args': ['--scope', 'policy'],
          'env': {'ZEPPBRIDGE_DATA_DIR': dataDir},
        },
      },
    });
  }

  Future<void> _copyConfig(String dataDir) async {
    final l10n = AppLocalizations.of(context);
    await Clipboard.setData(ClipboardData(text: _configJson(dataDir)));
    _toast(l10n.mcpCopyConfig);
  }

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final appInfo = ref.watch(appInfoProvider);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return Scaffold(
      appBar: AppBar(title: Text(l10n.mcpTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _SectionTitle(
                  icon: Icons.date_range,
                  color: AppPalette.pace(context),
                  title: l10n.mcpReadRange,
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _RangeChip(
                      label: l10n.mcpAllHistory,
                      selected: _readDays == null,
                      onTap: () => setState(() => _readDays = null),
                    ),
                    for (final days in [30, 90, 180, 365])
                      _RangeChip(
                        label: l10n.mcpDays(days),
                        selected: _readDays == days,
                        onTap: () => setState(() => _readDays = days),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _SectionTitle(
                  icon: Icons.checklist,
                  color: AppPalette.distance(context),
                  title: l10n.mcpCategories,
                ),
                const SizedBox(height: 4),
                _switchTile(l10n.mcpWorkouts, 'workouts', Icons.directions_run),
                _switchTile(l10n.mcpHeartRate, 'heartRate', Icons.favorite_outline),
                _switchTile(l10n.mcpCadence, 'cadence', Icons.speed),
                _switchTile(l10n.mcpSleep, 'sleep', Icons.bedtime_outlined),
                _switchTile(l10n.mcpRecovery, 'recovery', Icons.healing_outlined),
                _switchTile(l10n.mcpTraining, 'training', Icons.fitness_center),
                _switchTile(l10n.mcpBody, 'body', Icons.monitor_weight_outlined),
                _switchTile(l10n.mcpRoute, 'route', Icons.map_outlined),
                _switchTile(l10n.mcpJournal, 'journal', Icons.menu_book_outlined),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _Card(
            child: Column(
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.mcpAllowWrites),
                  value: _allowWrites,
                  onChanged: (value) => setState(() => _allowWrites = value),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.mcpAllowPublish),
                  value: _allowPublish,
                  onChanged: (value) => setState(() => _allowPublish = value),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _saving ? null : _save,
            icon: _saving
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.save_outlined),
            label: Text(l10n.save),
          ),
          const SizedBox(height: 20),
          _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _SectionTitle(
                  icon: Icons.terminal,
                  color: AppPalette.cadence(context),
                  title: l10n.mcpTitle,
                ),
                const SizedBox(height: 8),
                if (_binaryPath == null)
                  Text(
                    l10n.mcpMissingBinary,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.error,
                    ),
                  )
                else
                  SelectableText(
                    _binaryPath!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppPalette.tint(scheme.primary, alpha: .07),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: SelectableText(
                    _configJson(appInfo.dataDir),
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontFamily: 'monospace',
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerRight,
                  child: OutlinedButton.icon(
                    onPressed: _binaryPath == null
                        ? null
                        : () => _copyConfig(appInfo.dataDir),
                    icon: const Icon(Icons.copy, size: 16),
                    label: Text(l10n.mcpCopyConfig),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _switchTile(String title, String key, IconData icon) {
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      secondary: Icon(icon, size: 20),
      title: Text(title),
      value: _categories[key] ?? true,
      onChanged: (value) => setState(() => _categories[key] = value),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(padding: const EdgeInsets.all(16), child: child),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({
    required this.icon,
    required this.color,
    required this.title,
  });

  final IconData icon;
  final Color color;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: color.withValues(alpha: .12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 18, color: color),
        ),
        const SizedBox(width: 10),
        Text(
          title,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _RangeChip extends StatelessWidget {
  const _RangeChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: scheme.primaryContainer,
      labelStyle: TextStyle(
        color: selected ? scheme.onPrimaryContainer : scheme.onSurfaceVariant,
        fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
      ),
    );
  }
}
