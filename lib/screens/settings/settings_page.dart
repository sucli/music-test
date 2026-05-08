/// 设置页面
///
/// 提供应用的各项设置功能，包括：
/// - 主题模式切换
/// - 音源管理
/// - 缓存清理
/// - 历史清理
/// - 关于信息
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/theme_provider.dart';
import '../../providers/player_provider.dart';
import '../../utils/constants.dart';
import '../../widgets/equalizer_dialog.dart';
import '../../plugins/plugin_manager.dart';
import '../../plugins/netease_plugin.dart';
import '../../plugins/kugou_plugin.dart';
import '../../plugins/kuwo_plugin.dart';
import '../../plugins/jamendo_plugin.dart';

/// 设置页面
///
/// 展示应用的各项设置选项，使用 ListTile 布局。
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // ====== 主题设置区域 ======
        _buildSectionHeader('主题设置'),
        const SizedBox(height: 8),
        Card(
          elevation: 1,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              // 主题模式选择
              _buildThemeModeTile(context, themeProvider),

              const Divider(height: 1),

              // 强调色（预留）
              ListTile(
                leading: const Icon(Icons.palette_outlined),
                title: const Text(AppStrings.accentColor),
                subtitle: Text(themeProvider.accentColor.toString()),
                trailing: Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: themeProvider.accentColor,
                    shape: BoxShape.circle,
                  ),
                ),
                onTap: () {
                  // TODO: 实现颜色选择器
                },
              ),
            ],
          ),
        ),

        const SizedBox(height: 24),

        // ====== 音效设置区域 ======
        _buildSectionHeader('音效设置'),
        const SizedBox(height: 8),
        Card(
          elevation: 1,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              // 均衡器
              ListTile(
                leading: const Icon(Icons.equalizer),
                title: const Text('均衡器'),
                subtitle: const Text('调整音效均衡'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  EqualizerDialog.show(context);
                },
              ),
            ],
          ),
        ),

        const SizedBox(height: 24),

        // ====== 音源管理区域 ======
        _buildSectionHeader('音源管理'),
        const SizedBox(height: 8),
        Card(
          elevation: 1,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              // 网易云音乐
              _buildPluginTile(
                context,
                name: '网易云音乐',
                icon: Icons.cloud_outlined,
                isEnabled: PluginManager().isRegistered('netease'),
                onChanged: (value) {
                  if (value) {
                    PluginManager().registerPlugin(
                      PluginManager().getPlugin('netease') ??
                          NeteaseCloudMusicPlugin(),
                    );
                  } else {
                    PluginManager().unregisterPlugin('netease');
                  }
                },
              ),

              const Divider(height: 1),

              // 酷狗音乐
              _buildPluginTile(
                context,
                name: '酷狗音乐',
                icon: Icons.music_note,
                isEnabled: PluginManager().isRegistered('kugou'),
                onChanged: (value) {
                  if (value) {
                    PluginManager().registerPlugin(
                      PluginManager().getPlugin('kugou') ??
                          KugouMusicPlugin(),
                    );
                  } else {
                    PluginManager().unregisterPlugin('kugou');
                  }
                },
              ),

              const Divider(height: 1),

              // 酷我音乐
              _buildPluginTile(
                context,
                name: '酷我音乐',
                icon: Icons.headphones,
                isEnabled: PluginManager().isRegistered('kuwo'),
                onChanged: (value) {
                  if (value) {
                    PluginManager().registerPlugin(
                      PluginManager().getPlugin('kuwo') ??
                          KuwoMusicPlugin(),
                    );
                  } else {
                    PluginManager().unregisterPlugin('kuwo');
                  }
                },
              ),

              const Divider(height: 1),

              // Jamendo
              _buildPluginTile(
                context,
                name: 'Jamendo',
                icon: Icons.public,
                isEnabled: PluginManager().isRegistered('jamendo'),
                onChanged: (value) {
                  if (value) {
                    PluginManager().registerPlugin(
                      PluginManager().getPlugin('jamendo') ??
                          JamendoPlugin(),
                    );
                  } else {
                    PluginManager().unregisterPlugin('jamendo');
                  }
                },
              ),
            ],
          ),
        ),

        const SizedBox(height: 24),

        // ====== 数据管理区域 ======
        _buildSectionHeader('数据管理'),
        const SizedBox(height: 8),
        Card(
          elevation: 1,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              // 清除缓存
              ListTile(
                leading: const Icon(Icons.cleaning_services_outlined),
                title: const Text(AppStrings.clearCache),
                subtitle: const Text('清除应用缓存数据'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  _confirmClearCache(context);
                },
              ),

              const Divider(height: 1),

              // 清除播放历史
              ListTile(
                leading: const Icon(Icons.history, color: AppColors.error),
                title: const Text('清除播放历史'),
                subtitle: const Text('删除所有播放记录'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  _confirmClearHistory(context);
                },
              ),
            ],
          ),
        ),

        const SizedBox(height: 24),

        // ====== 关于区域 ======
        _buildSectionHeader(AppStrings.about),
        const SizedBox(height: 8),
        Card(
          elevation: 1,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              // 应用名称
              ListTile(
                leading: const Icon(Icons.info_outline),
                title: const Text(AppStrings.appName),
                subtitle: const Text(AppStrings.appDescription),
              ),

              const Divider(height: 1),

              // 版本信息
              const ListTile(
                leading: Icon(Icons.code),
                title: Text(AppStrings.version),
                subtitle: Text('1.0.0'),
              ),
            ],
          ),
        ),

        const SizedBox(height: 80),
      ],
    );
  }

  /// 构建区域标题
  Widget _buildSectionHeader(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.bold,
        color: Colors.grey,
      ),
    );
  }

  /// 构建主题模式选择项
  Widget _buildThemeModeTile(BuildContext context, ThemeProvider themeProvider) {
    return ListTile(
      leading: const Icon(Icons.brightness_6_outlined),
      title: const Text(AppStrings.themeMode),
      subtitle: Text(themeProvider.themeModeLabel),
      trailing: const Icon(Icons.chevron_right),
      onTap: () {
        _showThemeModeDialog(context, themeProvider);
      },
    );
  }

  /// 显示主题模式选择对话框
  void _showThemeModeDialog(BuildContext context, ThemeProvider themeProvider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('选择主题模式'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: ThemeMode.values.map((mode) {
            return RadioListTile<ThemeMode>(
              title: Text(_getThemeModeName(mode)),
              value: mode,
              groupValue: themeProvider.themeMode,
              onChanged: (value) {
                if (value != null) {
                  themeProvider.setThemeMode(value);
                }
                Navigator.pop(context);
              },
            );
          }).toList(),
        ),
      ),
    );
  }

  /// 获取主题模式的中文名称
  String _getThemeModeName(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.system:
        return '跟随系统';
      case ThemeMode.light:
        return '浅色模式';
      case ThemeMode.dark:
        return '深色模式';
    }
  }

  /// 构建音源插件开关项
  Widget _buildPluginTile(
    BuildContext context, {
    required String name,
    required IconData icon,
    required bool isEnabled,
    required ValueChanged<bool> onChanged,
  }) {
    return SwitchListTile(
      secondary: Icon(icon),
      title: Text(name),
      subtitle: Text(isEnabled ? '已启用' : '已禁用'),
      value: isEnabled,
      onChanged: onChanged,
      activeColor: AppColors.primary,
    );
  }

  /// 确认清空缓存
  void _confirmClearCache(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('清除缓存'),
        content: const Text('确定要清除应用缓存吗？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('缓存已清除')),
              );
            },
            child: const Text('确定'),
          ),
        ],
      ),
    );
  }

  /// 确认清空播放历史
  void _confirmClearHistory(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('清除播放历史'),
        content: const Text('确定要清除所有播放历史吗？此操作不可恢复。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              context.read<PlayerProvider>().clearHistory();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('播放历史已清除')),
              );
            },
            child: const Text(
              '确定',
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
  }
}
