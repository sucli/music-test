/// 搜索状态管理
///
/// 负责管理搜索关键词、搜索结果、搜索历史等状态，
/// 通过 PluginManager 跨音源搜索并合并结果。
library;

import 'dart:async';
import 'package:flutter/foundation.dart';

import '../models/song.dart';
import '../plugins/plugin_manager.dart';
import '../services/storage_service.dart';

/// 搜索提供者
///
/// 负责统一搜索逻辑，协调插件管理器跨音源搜索，
/// 并管理搜索历史的持久化。
class SearchProvider extends ChangeNotifier {
  final PluginManager _pluginManager = PluginManager();
  final StorageService _storageService = StorageService();

  // ====== 状态字段 ======

  /// 搜索关键词
  String _keyword = '';

  /// 搜索结果
  List<Song> _searchResults = [];

  /// 是否正在加载
  bool _isLoading = false;

  /// 错误信息
  String? _error;

  /// 搜索历史
  List<String> _searchHistory = [];

  /// 搜索任务的取消令牌
  Completer<void>? _searchCancelToken;

  // ====== 公开状态 ======

  String get keyword => _keyword;
  List<Song> get searchResults => List.unmodifiable(_searchResults);
  bool get isLoading => _isLoading;
  String? get error => _error;
  List<String> get searchHistory => List.unmodifiable(_searchHistory);

  /// 搜索结果是否为空
  bool get hasResults => _searchResults.isNotEmpty;

  /// 是否有错误
  bool get hasError => _error != null;

  /// 初始化搜索服务，加载搜索历史
  void init() {
    loadSearchHistory();
  }

  /// 执行搜索
  ///
  /// 并发搜索所有已注册的活跃插件，合并结果。
  /// 搜索前会自动取消上一次未完成的搜索。
  ///
  /// [keyword] 搜索关键词，不能为空
  Future<void> search(String keyword) async {
    final trimmedKeyword = keyword.trim();
    if (trimmedKeyword.isEmpty) {
      _error = '搜索关键词不能为空';
      notifyListeners();
      return;
    }

    // 取消上一次搜索
    if (_isLoading && _searchCancelToken != null && !_searchCancelToken!.isCompleted) {
      _searchCancelToken!.complete();
    }

    _keyword = trimmedKeyword;
    _isLoading = true;
    _error = null;
    _searchResults = [];
    _searchCancelToken = Completer<void>();
    notifyListeners();

    // 添加到搜索历史
    _addToSearchHistory(trimmedKeyword);

    try {
      final results = await _pluginManager.searchAll(trimmedKeyword);

      // 检查是否已取消
      if (_searchCancelToken != null && _searchCancelToken!.isCompleted) {
        return;
      }

      _searchResults = results;
      _isLoading = false;

      if (results.isEmpty) {
        _error = '未找到相关歌曲';
      }

      notifyListeners();
    } catch (e) {
      if (_searchCancelToken != null && _searchCancelToken!.isCompleted) {
        return;
      }

      _isLoading = false;
      _error = '搜索失败: ${e.toString()}';
      debugPrint('[SearchProvider] 搜索出错: $e');
      notifyListeners();
    }
  }

  /// 清空搜索结果和关键词
  void clearResults() {
    _keyword = '';
    _searchResults = [];
    _error = null;
    _isLoading = false;
    _searchCancelToken = null;
    notifyListeners();
  }

  /// 加载搜索历史
  void loadSearchHistory() {
    try {
      _searchHistory = _storageService.getSearchHistory();
      notifyListeners();
    } catch (e) {
      debugPrint('[SearchProvider] 加载搜索历史失败: $e');
      _searchHistory = [];
    }
  }

  /// 清空搜索历史
  Future<void> clearSearchHistory() async {
    try {
      await _storageService.clearSearchHistory();
      _searchHistory = [];
      notifyListeners();
    } catch (e) {
      debugPrint('[SearchProvider] 清空搜索历史失败: $e');
    }
  }

  /// 添加关键词到搜索历史
  void _addToSearchHistory(String keyword) {
    _searchHistory.remove(keyword);
    _searchHistory.insert(0, keyword);

    // 限制历史记录数量
    if (_searchHistory.length > 20) {
      _searchHistory = _searchHistory.sublist(0, 20);
    }

    // 持久化
    try {
      _storageService.saveSearchHistory(_searchHistory);
    } catch (e) {
      debugPrint('[SearchProvider] 保存搜索历史失败: $e');
    }
  }

  /// 移除单条搜索历史
  void removeSearchHistoryItem(String keyword) {
    _searchHistory.remove(keyword);
    try {
      _storageService.saveSearchHistory(_searchHistory);
    } catch (e) {
      debugPrint('[SearchProvider] 移除搜索历史条目失败: $e');
    }
    notifyListeners();
  }

  @override
  void dispose() {
    if (_searchCancelToken != null && !_searchCancelToken!.isCompleted) {
      _searchCancelToken!.complete();
    }
    super.dispose();
  }
}
