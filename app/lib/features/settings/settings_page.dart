import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/mark.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/data/core.dart';
import 'package:pacebridge/features/settings/settings_tiles.dart';
import 'package:pacebridge/l10n/app_localizations.dart';
import 'package:pacebridge/widgets/ui.dart';

enum SettingsPageSection { all, account, data, about }

class SettingsPage extends ConsumerWidget {
  const SettingsPage({this.section = SettingsPageSection.all, super.key});

  final SettingsPageSection section;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tones = AppTones.of(context);
    final appInfo = ref.watch(appInfoProvider);
    final groups = <Widget>[];
    void addGroup(Widget group) {
      if (groups.isNotEmpty) {
        groups.add(const SizedBox(height: AppSpace.card));
      }
      groups.add(StaggerIn(index: groups.length ~/ 2, child: group));
    }

    if (section == SettingsPageSection.all ||
        section == SettingsPageSection.account) {
      addGroup(
        _SettingsSection(
          title: l10n.settingsSectionAccount,
          children: const [
            SettingsAccountTile(),
            SettingsAdvancedAccountTile(),
          ],
        ),
      );
      addGroup(
        _SettingsSection(
          title: l10n.settingsSectionSync,
          children: const [SettingsSyncTile(), SettingsSyncRangeTile()],
        ),
      );
    }
    if (section == SettingsPageSection.all) {
      addGroup(
        _SettingsSection(
          title: l10n.settingsSectionAi,
          children: const [SettingsAiTile()],
        ),
      );
    }
    if (section == SettingsPageSection.all ||
        section == SettingsPageSection.data) {
      addGroup(
        _SettingsSection(
          title: l10n.settingsSectionData,
          children: [
            SettingsMenuRow(
              icon: LucideIcons.folderOpen,
              iconColor: tones.info,
              title: l10n.settingsDataDir,
              subtitle: appInfo.dataDir.isEmpty
                  ? l10n.settingsAppData
                  : appInfo.dataDir,
            ),
            const SettingsImportDataTile(),
            const SettingsOpenDataDirTile(),
            const SettingsClearLocalDataTile(),
          ],
        ),
      );
      addGroup(
        const _SettingsSection(
          children: [SettingsMcpTile(), SettingsPrivacyTile()],
        ),
      );
    }
    if (section == SettingsPageSection.all) {
      addGroup(
        _SettingsSection(
          children: [
            SettingsMenuRow(
              icon: LucideIcons.info,
              iconColor: tones.textSecondary,
              title: l10n.settingsAbout,
              subtitle:
                  '${l10n.version} 0.1.0 · schema ${appInfo.schemaVersion}',
            ),
          ],
        ),
      );
    }
    if (section == SettingsPageSection.about) {
      addGroup(
        _AboutIdentityCard(
          appTitle: l10n.appTitle,
          versionLine:
              '${l10n.version} 0.1.0 · schema ${appInfo.schemaVersion}',
        ),
      );
      addGroup(const _SettingsSection(children: [SettingsPrivacyTile()]));
    }
    final title = switch (section) {
      SettingsPageSection.account => l10n.settingsAccount,
      SettingsPageSection.data => l10n.settingsData,
      SettingsPageSection.about => l10n.settingsAbout,
      SettingsPageSection.all => l10n.navSettings,
    };
    return PageScaffold(
      title: title,
      maxWidth: 760,
      body: PageBody(children: groups),
    );
  }
}

/// 一组设置项：上方可选轻量分组标题，卡片内每行用缩进细线隔开。
class _SettingsSection extends StatelessWidget {
  const _SettingsSection({required this.children, this.title});

  final List<Widget> children;
  final String? title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (title != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
            child: Text(
              title!,
              style: theme.textTheme.labelMedium?.copyWith(
                color: tones.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        Panel(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (var index = 0; index < children.length; index++) ...[
                if (index > 0)
                  const Divider(height: 1, indent: 62, endIndent: 16),
                children[index],
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _AboutIdentityCard extends StatelessWidget {
  const _AboutIdentityCard({required this.appTitle, required this.versionLine});

  final String appTitle;
  final String versionLine;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    return Panel(
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: tones.raised,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: tones.hairline),
            ),
            child: const Center(child: AppMark(size: 28)),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  appTitle,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  versionLine,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: tones.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
