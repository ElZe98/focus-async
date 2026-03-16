import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/settings_provider.dart';
import '../../../core/sync/sync_status_provider.dart';
import '../../../core/sync/sync_manager.dart';
import 'package:intl/intl.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settingsAsync = ref.watch(settingsProvider);
    final syncStatus = ref.watch(syncStatusProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('设置')),
      body: settingsAsync.when(
        data: (settings) {
          final notifier = ref.read(settingsProvider.notifier);

          return ListView(
            padding: const EdgeInsets.all(24),
            children: [
              const _SectionTitle(title: '计时配置'),
              _buildSettingItem(
                context,
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                  title: const Text('专注时长'),
                  trailing: Text('${settings.focusDuration ~/ 60} 分钟', style: const TextStyle(fontWeight: FontWeight.w600)),
                  onTap: () => _showDurationPicker(
                    context, 
                    '专注时长 (分钟)', 
                    settings.focusDuration ~/ 60, 
                    (val) => notifier.updateSetting(focusDuration: val * 60)
                  ),
                ),
              ),
              const SizedBox(height: 12),
              _buildSettingItem(
                context,
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                  title: const Text('短休息'),
                  trailing: Text('${settings.shortBreakDuration ~/ 60} 分钟', style: const TextStyle(fontWeight: FontWeight.w600)),
                  onTap: () => _showDurationPicker(
                    context, 
                    '短休息 (分钟)', 
                    settings.shortBreakDuration ~/ 60, 
                    (val) => notifier.updateSetting(shortBreakDuration: val * 60)
                  ),
                ),
              ),
              const SizedBox(height: 12),
              _buildSettingItem(
                context,
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                  title: const Text('长休息'),
                  trailing: Text('${settings.longBreakDuration ~/ 60} 分钟', style: const TextStyle(fontWeight: FontWeight.w600)),
                  onTap: () => _showDurationPicker(
                    context, 
                    '长休息 (分钟)', 
                    settings.longBreakDuration ~/ 60, 
                    (val) => notifier.updateSetting(longBreakDuration: val * 60)
                  ),
                ),
              ),
              const SizedBox(height: 32),
              const _SectionTitle(title: '自动化选项'),
              _buildSettingItem(
                context,
                child: SwitchListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                  title: const Text('自动开始休息'),
                  value: settings.autoStartBreak,
                  onChanged: (bool value) => notifier.updateSetting(autoStartBreak: value),
                  activeThumbColor: Theme.of(context).primaryColor,
                ),
              ),
              const SizedBox(height: 12),
              _buildSettingItem(
                context,
                child: SwitchListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                  title: const Text('开机自启动 (Windows/桌面)'),
                  subtitle: const Text('系统启动时自动运行 Focus Sync', style: TextStyle(fontSize: 12)),
                  value: settings.isLaunchAtStartup,
                  onChanged: (bool value) => notifier.updateSetting(isLaunchAtStartup: value),
                  activeThumbColor: Theme.of(context).primaryColor,
                ),
              ),
              const SizedBox(height: 32),
              const _SectionTitle(title: '云同步'),
              _buildSettingItem(
                context,
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                  title: const Text('同步状态'),
                  subtitle: Text(
                    syncStatus.isSyncing 
                      ? '正在同步数据...' 
                      : (syncStatus.lastSyncAt != null 
                          ? '上次同步: ${DateFormat('yyyy-MM-dd HH:mm').format(DateTime.parse(syncStatus.lastSyncAt!).toLocal())}' 
                          : '尚未同步'),
                    style: TextStyle(
                      color: syncStatus.isSyncing ? Theme.of(context).primaryColor : null,
                      fontWeight: syncStatus.isSyncing ? FontWeight.bold : null,
                    ),
                  ),
                  trailing: syncStatus.isSyncing
                    ? SizedBox(
                        width: 20, 
                        height: 20, 
                        child: CircularProgressIndicator(strokeWidth: 2, color: Theme.of(context).primaryColor)
                      )
                    : Icon(
                        syncStatus.lastSyncAt != null ? Icons.cloud_done_outlined : Icons.cloud_off, 
                        size: 20,
                        color: syncStatus.lastSyncAt != null ? Colors.green : Colors.grey,
                      ),
                  onTap: () {
                    if (!syncStatus.isSyncing) {
                      ref.read(syncProvider).sync(force: true);
                    }
                  },
                ),
              ),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(
          child: Text('加载设置失败: $error', style: const TextStyle(color: Colors.red)),
        ),
      ),
    );
  }

  Widget _buildSettingItem(BuildContext context, {required Widget child}) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
      ),
      child: child,
    );
  }

  void _showDurationPicker(BuildContext context, String title, int currentValue, Function(int) onSaved) {
    showDialog(
      context: context,
      builder: (context) {
        int selected = currentValue;
        return AlertDialog(
          backgroundColor: Theme.of(context).colorScheme.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)), // Squircle dialog
          title: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          content: StatefulBuilder(
            builder: (context, setState) {
              return SizedBox(
                height: 150,
                child: ScrollConfiguration(
                  behavior: ScrollConfiguration.of(context).copyWith(
                    dragDevices: {
                      PointerDeviceKind.touch,
                      PointerDeviceKind.mouse,
                      PointerDeviceKind.trackpad,
                    },
                  ),
                  child: ListWheelScrollView.useDelegate(
                    itemExtent: 40,
                    perspective: 0.005,
                    diameterRatio: 1.2,
                    physics: const FixedExtentScrollPhysics(),
                    controller: FixedExtentScrollController(initialItem: selected - 1),
                    onSelectedItemChanged: (index) {
                      setState(() => selected = index + 1);
                    },
                    childDelegate: ListWheelChildBuilderDelegate(
                    childCount: 90,
                      builder: (context, index) {
                        final val = index + 1;
                        return Center(
                          child: Text(
                            '$val',
                            style: TextStyle(
                              fontSize: val == selected ? 24 : 18,
                              fontWeight: val == selected ? FontWeight.w800 : FontWeight.w500,
                              color: val == selected ? Theme.of(context).primaryColor : Theme.of(context).textTheme.bodyMedium?.color,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              );
            }
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('取消'),
            ),
            TextButton(
              onPressed: () {
                onSaved(selected);
                Navigator.pop(context);
              },
              child: Text('保存', style: TextStyle(color: Theme.of(context).primaryColor)),
            ),
          ],
        );
      },
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Text(
        title,
        style: TextStyle(
          color: Theme.of(context).primaryColor,
          fontSize: 12,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.5,
        ),
      ),
    );
  }
}
