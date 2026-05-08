/// 搜索页面
///
/// 提供歌曲搜索功能，包括：
/// - 顶部搜索栏
/// - 搜索历史标签
/// - 搜索结果列表
/// - 加载和空状态处理
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/search_provider.dart';
import '../../providers/player_provider.dart';
import '../../utils/constants.dart';
import '../../widgets/song_list_tile.dart';
import '../../widgets/empty_state.dart';

/// 搜索页面
///
/// 集成 SearchProvider 进行搜索操作，
/// 集成 PlayerProvider 进行歌曲播放。
class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  /// 搜索框控制器
  final TextEditingController _searchController = TextEditingController();

  /// 搜索框焦点节点
  final FocusNode _searchFocusNode = FocusNode();

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  /// 执行搜索
  void _performSearch(String keyword) {
    if (keyword.trim().isEmpty) return;
    context.read<SearchProvider>().search(keyword);
    _searchFocusNode.unfocus();
  }

  /// 清除搜索结果和输入
  void _clearSearch() {
    _searchController.clear();
    context.read<SearchProvider>().clearResults();
  }

  @override
  Widget build(BuildContext context) {
    final searchProvider = context.watch<SearchProvider>();
    final playerProvider = context.watch<PlayerProvider>();

    return Column(
      children: [
        // ====== 搜索栏 ======
        _buildSearchBar(),

        // ====== 搜索内容区域 ======
        Expanded(
          child: _buildContent(searchProvider, playerProvider),
        ),
      ],
    );
  }

  /// 构建搜索栏
  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: TextField(
        controller: _searchController,
        focusNode: _searchFocusNode,
        decoration: InputDecoration(
          hintText: '搜索歌曲、歌手、专辑',
          prefixIcon: const Icon(Icons.search, color: Colors.grey),
          suffixIcon: _searchController.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear, color: Colors.grey),
                  onPressed: _clearSearch,
                )
              : null,
          filled: true,
          fillColor: Theme.of(context).colorScheme.surfaceContainerHighest,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 12,
          ),
        ),
        onSubmitted: _performSearch,
        onChanged: (value) {
          // 更新清除按钮显示状态
          setState(() {});
        },
      ),
    );
  }

  /// 构建内容区域
  Widget _buildContent(SearchProvider searchProvider, PlayerProvider playerProvider) {
    // 加载状态
    if (searchProvider.isLoading) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text(
              AppStrings.searching,
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      );
    }

    // 搜索结果
    if (searchProvider.hasResults) {
      return _buildSearchResults(searchProvider, playerProvider);
    }

    // 错误状态
    if (searchProvider.hasError) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.error_outline,
              color: AppColors.error,
              size: 48,
            ),
            const SizedBox(height: 16),
            Text(
              searchProvider.error ?? '搜索失败',
              style: const TextStyle(color: Colors.grey),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    // 空状态 - 显示搜索历史
    return _buildSearchHistory(searchProvider);
  }

  /// 构建搜索结果列表
  Widget _buildSearchResults(SearchProvider searchProvider, PlayerProvider playerProvider) {
    final results = searchProvider.searchResults;

    return Column(
      children: [
        // 结果数量提示
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              Text(
                '共找到 ${results.length} 首歌曲',
                style: TextStyle(
                  color: Colors.grey[600],
                  fontSize: 13,
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: () {
                  // 从搜索结果中播放全部
                  if (results.isNotEmpty) {
                    playerProvider.playFromPlaylist(results, 0);
                  }
                },
                child: const Text('播放全部'),
              ),
            ],
          ),
        ),

        // 歌曲列表
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.only(bottom: 80),
            itemCount: results.length,
            itemBuilder: (context, index) {
              final song = results[index];
              return SongListTile(
                song: song,
                index: index,
                showIndex: true,
                onTap: () {
                  playerProvider.playFromPlaylist(results, index);
                },
              );
            },
          ),
        ),
      ],
    );
  }

  /// 构建搜索历史视图
  Widget _buildSearchHistory(SearchProvider searchProvider) {
    final history = searchProvider.searchHistory;

    if (history.isEmpty) {
      return const EmptyState(
        icon: Icons.search,
        text: AppStrings.emptySearch,
      );
    }

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 标题行
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                '搜索历史',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              TextButton.icon(
                onPressed: () {
                  _confirmClearHistory(searchProvider);
                },
                icon: const Icon(Icons.delete_outline, size: 18),
                label: const Text('清空'),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // 搜索历史标签
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: history.map((keyword) {
              return _SearchHistoryChip(
                keyword: keyword,
                onTap: () {
                  _searchController.text = keyword;
                  _performSearch(keyword);
                },
                onDelete: () {
                  searchProvider.removeSearchHistoryItem(keyword);
                },
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  /// 确认清空搜索历史
  void _confirmClearHistory(SearchProvider searchProvider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('清空搜索历史'),
        content: const Text('确定要清空所有搜索历史吗？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              searchProvider.clearSearchHistory();
            },
            child: const Text(
              '清空',
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
  }
}

/// 搜索历史标签组件
class _SearchHistoryChip extends StatelessWidget {
  /// 搜索关键词
  final String keyword;

  /// 点击回调
  final VoidCallback onTap;

  /// 删除回调
  final VoidCallback onDelete;

  const _SearchHistoryChip({
    required this.keyword,
    required this.onTap,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Chip(
      label: Text(keyword),
      deleteIcon: const Icon(Icons.close, size: 16),
      onDeleted: onDelete,
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      visualDensity: VisualDensity.compact,
      side: BorderSide.none,
    );
  }
}
