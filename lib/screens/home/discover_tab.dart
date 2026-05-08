/// 发现/推荐页面
///
/// 展示推荐歌单、最近播放历史和喜欢的歌曲。
/// 支持下拉刷新和 Shimmer 加载骨架屏效果。
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/player_provider.dart';
import '../../models/song.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';
import '../../widgets/song_list_tile.dart';
import '../../widgets/loading_shimmer.dart';
import '../../widgets/empty_state.dart';

/// 发现页面标签
///
/// 显示推荐歌单网格、最近播放历史和喜欢的歌曲。
class DiscoverTab extends StatefulWidget {
  const DiscoverTab({super.key});

  @override
  State<DiscoverTab> createState() => _DiscoverTabState();
}

class _DiscoverTabState extends State<DiscoverTab> {
  /// 是否正在加载
  bool _isLoading = true;

  /// 推荐歌单占位数据（实际项目中应从 API 获取）
  final List<Map<String, String>> _recommendedPlaylists = [
    {'name': '每日推荐', 'cover': ''},
    {'name': '热门榜单', 'cover': ''},
    {'name': '新歌速递', 'cover': ''},
    {'name': '私人FM', 'cover': ''},
    {'name': '华语经典', 'cover': ''},
    {'name': '欧美流行', 'cover': ''},
  ];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  /// 加载页面数据
  ///
  /// 模拟网络请求延迟后设置加载状态为完成。
  Future<void> _loadData() async {
    // 模拟加载延迟
    await Future.delayed(const Duration(milliseconds: 800));
    if (mounted) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  /// 下拉刷新回调
  Future<void> _onRefresh() async {
    setState(() {
      _isLoading = true;
    });
    await _loadData();
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _onRefresh,
      child: _isLoading
          ? const _DiscoverShimmer()
          : _DiscoverContent(
              recommendedPlaylists: _recommendedPlaylists,
            ),
    );
  }
}

/// 发现页面加载骨架屏
class _DiscoverShimmer extends StatelessWidget {
  const _DiscoverShimmer();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // 推荐歌单标题骨架
        const LoadingShimmer(
          width: 120,
          height: 24,
        ),
        const SizedBox(height: 12),

        // 推荐歌单网格骨架
        SizedBox(
          height: 200,
          child: GridView.builder(
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.5,
            ),
            itemCount: 4,
            itemBuilder: (context, index) {
              return const LoadingShimmer(
                width: double.infinity,
                height: double.infinity,
                borderRadius: 12,
              );
            },
          ),
        ),
        const SizedBox(height: 24),

        // 最近播放标题骨架
        const LoadingShimmer(
          width: 100,
          height: 24,
        ),
        const SizedBox(height: 12),

        // 歌曲列表骨架
        ...List.generate(
          3,
          (_) => const Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: LoadingShimmer(
              width: double.infinity,
              height: 64,
              borderRadius: 8,
            ),
          ),
        ),
      ],
    );
  }
}

/// 发现页面内容
class _DiscoverContent extends StatelessWidget {
  /// 推荐歌单列表
  final List<Map<String, String>> recommendedPlaylists;

  const _DiscoverContent({required this.recommendedPlaylists});

  @override
  Widget build(BuildContext context) {
    final playerProvider = context.watch<PlayerProvider>();
    final playHistory = playerProvider.playHistory;
    final likedSongIds = playerProvider.likedSongIds;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // ====== 推荐歌单区域 ======
        _buildSectionTitle('推荐歌单'),
        const SizedBox(height: 12),
        _buildPlaylistGrid(context),

        const SizedBox(height: 24),

        // ====== 最近播放区域 ======
        _buildSectionTitle('最近播放'),
        const SizedBox(height: 12),
        if (playHistory.isEmpty)
          const EmptyState(
            icon: Icons.history,
            text: AppStrings.emptyHistory,
          )
        else
          ...playHistory.take(5).map((song) {
            final index = playHistory.indexOf(song);
            return SongListTile(
              song: song,
              index: index,
              onTap: () {
                playerProvider.playFromPlaylist(playHistory, index);
              },
            );
          }),

        const SizedBox(height: 24),

        // ====== 喜欢的歌曲区域 ======
        _buildSectionTitle('喜欢的歌曲'),
        const SizedBox(height: 12),
        if (likedSongIds.isEmpty)
          const EmptyState(
            icon: Icons.favorite_border,
            text: AppStrings.emptyLiked,
          )
        else
          ...playHistory
              .where((song) => likedSongIds.contains(song.id))
              .take(5)
              .map((song) {
            return SongListTile(
              song: song,
              index: 0,
              onTap: () {
                playerProvider.playSong(song);
              },
              trailing: const Icon(
                Icons.favorite,
                color: AppColors.secondary,
                size: 20,
              ),
            );
          }),

        // 底部留白
        const SizedBox(height: 80),
      ],
    );
  }

  /// 构建区域标题
  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.bold,
      ),
    );
  }

  /// 构建推荐歌单网格（2列布局）
  Widget _buildPlaylistGrid(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 1.5,
      ),
      itemCount: recommendedPlaylists.length,
      itemBuilder: (context, index) {
        final playlist = recommendedPlaylists[index];
        return _PlaylistCard(
          name: playlist['name'] ?? '',
          coverUrl: playlist['cover'] ?? '',
        );
      },
    );
  }
}

/// 推荐歌单卡片
class _PlaylistCard extends StatelessWidget {
  /// 歌单名称
  final String name;

  /// 封面图片URL
  final String coverUrl;

  const _PlaylistCard({
    required this.name,
    required this.coverUrl,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      elevation: 2,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // 封面背景
          if (coverUrl.isNotEmpty)
            Image.network(
              coverUrl,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return _buildPlaceholder();
              },
            )
          else
            _buildPlaceholder(),

          // 渐变遮罩
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.transparent,
                  Colors.black.withOpacity(0.6),
                ],
              ),
            ),
          ),

          // 歌单名称
          Positioned(
            left: 10,
            bottom: 10,
            right: 10,
            child: Text(
              name,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  /// 构建占位图
  Widget _buildPlaceholder() {
    return Container(
      color: AppColors.primaryLight,
      child: const Center(
        child: Icon(
          Icons.music_note,
          color: Colors.white,
          size: 40,
        ),
      ),
    );
  }
}
