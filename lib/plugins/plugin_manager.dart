/// 插件管理器 - 单例模式
///
/// 负责管理所有已注册的音乐源插件，
/// 提供统一的搜索、注册和优先级排序功能。
library;

import 'dart:async';

import '../models/song.dart';
import 'music_source_plugin.dart';
import 'netease_plugin.dart';
import 'kugou_plugin.dart';
import 'kuwo_plugin.dart';
import 'jamendo_plugin.dart';

class PluginManager {
  /// 单例实例
  static final PluginManager _instance = PluginManager._internal();

  factory PluginManager() => _instance;

  PluginManager._internal();
  /// 注册默认插件
  ///
  /// 注册所有内置的音乐源插件。
  /// 应在应用启动时调用一次。
  void registerDefaultPlugins() {
    registerPlugin(NeteaseCloudMusicPlugin());
    registerPlugin(KugouMusicPlugin());
    registerPlugin(KuwoMusicPlugin());
    registerPlugin(JamendoPlugin());
  }

  /// 已注册的插件映射表（插件ID -> 插件实例）
  final Map<String, MusicSourcePlugin> _plugins = {};

  /// 插件优先级顺序（ID列表，越靠前优先级越高）
  List<String> _pluginOrder = [];

  /// 注册插件
  ///
  /// 如果插件ID已存在则替换，同时更新优先级顺序
  void registerPlugin(MusicSourcePlugin plugin) {
    _plugins[plugin.id] = plugin;
    if (!_pluginOrder.contains(plugin.id)) {
      _pluginOrder.add(plugin.id);
    }
  }

  /// 注销插件
  ///
  /// [pluginId] 要注销的插件ID
  void unregisterPlugin(String pluginId) {
    _plugins.remove(pluginId);
    _pluginOrder.remove(pluginId);
  }

  /// 获取指定插件
  ///
  /// [pluginId] 插件ID
  /// 返回插件实例，不存在则返回null
  MusicSourcePlugin? getPlugin(String pluginId) {
    return _plugins[pluginId];
  }

  /// 获取所有已注册插件列表（按优先级排序）
  List<MusicSourcePlugin> getAllPlugins() {
    final allPlugins = <MusicSourcePlugin>[];
    // 先按优先级顺序添加
    for (final pluginId in _pluginOrder) {
      final plugin = _plugins[pluginId];
      if (plugin != null) {
        allPlugins.add(plugin);
      }
    }
    // 再添加不在顺序列表中的插件（新注册但未排序的）
    for (final entry in _plugins.entries) {
      if (!_pluginOrder.contains(entry.key)) {
        allPlugins.add(entry.value);
      }
    }
    return allPlugins;
  }

  /// 获取所有已初始化的插件列表（按优先级排序）
  List<MusicSourcePlugin> getActivePlugins() {
    return getAllPlugins().where((p) => p.isInitialized).toList();
  }

  /// 设置插件优先级顺序
  ///
  /// [pluginIds] 插件ID列表，越靠前优先级越高
  /// 不在列表中的插件会被追加到末尾
  void setPluginOrder(List<String> pluginIds) {
    // 只保留实际存在的插件ID
    _pluginOrder = pluginIds.where((id) => _plugins.containsKey(id)).toList();
    // 追加未在顺序列表中的插件
    for (final id in _plugins.keys) {
      if (!_pluginOrder.contains(id)) {
        _pluginOrder.add(id);
      }
    }
  }

  /// 搜索所有已初始化插件并合并结果
  ///
  /// 并发搜索所有活跃插件，按插件优先级顺序合并结果。
  /// 每个插件独立搜索，单个插件失败不影响其他插件。
  ///
  /// [keyword] 搜索关键词
  ///
  /// 返回合并后的歌曲列表
  Future<List<Song>> searchAll(String keyword) async {
    final activePlugins = getActivePlugins();
    if (activePlugins.isEmpty) {
      return [];
    }

    // 并发搜索所有插件
    final futures = activePlugins.map((plugin) async {
      try {
        final result = await plugin.search(keyword);
        return result.songs;
      } catch (e) {
        // 单个插件搜索失败时打印错误并返回空列表
        print('[PluginManager] 插件 ${plugin.name} 搜索失败: $e');
        return <Song>[];
      }
    });

    final results = await Future.wait(futures);

    // 按插件优先级顺序合并结果
    final mergedSongs = <Song>[];
    for (final songs in results) {
      mergedSongs.addAll(songs);
    }
    return mergedSongs;
  }

  /// 获取已注册插件数量
  int get pluginCount => _plugins.length;

  /// 检查插件是否已注册
  bool isRegistered(String pluginId) => _plugins.containsKey(pluginId);
}
