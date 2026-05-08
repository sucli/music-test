/// 歌单管理页面
///
/// 展示用户创建的所有本地歌单列表，支持：
/// - 长按删除歌单
/// - 点击进入歌单详情
/// - 浮动按钮创建新歌单
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/playlist_provider.dart';
import '../../providers/player_provider.dart';
import '../../models/playlist.dart';
import '../../utils/constants.dart';
import '../../widgets/empty_state.dart';

/// 歌单管理标签页
///
/// 列出所有用户歌单，提供创建和删除功能。
class PlaylistTab extends StatefulWidget {
  const PlaylistTab({super.key});

  @override
  State<PlaylistTab> createState() => _PlaylistTabState();
}

class _PlaylistTabState extends State<PlaylistTab> {
  @override
  Widget build(BuildContext context) {
    final playlistProvider = context.watch<PlaylistProvider>();
    final playlists = playlistProvider.playlists;
    final isLoading = playlistProvider.isLoading;

    return Scaffold(
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : playlists.isEmpty
              ? const EmptyState(
                  icon: Icons.queue_music_outlined,
                  text: '还没有歌单，点击右下角创建一个吧',
                  actionLabel: '创建歌单',
                )
              : _buildPlaylistList(context, playlists),

      // 浮动按钮：创建新歌单
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showCreatePlaylistDialog(context),
        backgroundColor: AppColors.primary,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  /// 构建歌单列表
  Widget _buildPlaylistList(BuildContext context, List<Playlist> playlists) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: playlists.length,
      itemBuilder: (context, index) {
        final playlist = playlists[index];
        return _PlaylistTile(
          playlist: playlist,
          onTap: () => _openPlaylistDetail(context, playlist),
          onLongPress: () => _confirmDeletePlaylist(context, playlist),
        );
      },
    );
  }

  /// 打开歌单详情页
  void _openPlaylistDetail(BuildContext context, Playlist playlist) {
    final playlistProvider = context.read<PlaylistProvider>();
    playlistProvider.loadPlaylistDetail(playlist.id);

    // 导航到歌单详情页（实际项目中需要创建 PlaylistDetailPage）
    // Navigator.push(
    //   context,
    //   MaterialPageRoute(
    //     builder: (_) => PlaylistDetailPage(playlistId: playlist.id),
    //   ),
    // );

    // 暂时显示加载中提示
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('正在加载歌单: ${playlist.name}')),
    );
  }

  /// 确认删除歌单对话框
  void _confirmDeletePlaylist(BuildContext context, Playlist playlist) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('删除歌单'),
        content: Text('确定要删除歌单"${playlist.name}"吗？此操作不可恢复。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              try {
                await context.read<PlaylistProvider>().deletePlaylist(playlist.id);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text(AppStrings.playlistDeleted)),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('删除失败: $e')),
                  );
                }
              }
            },
            child: const Text(
              '删除',
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
  }

  /// 显示创建歌单对话框
  void _showCreatePlaylistDialog(BuildContext context) {
    final nameController = TextEditingController();
    final descController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('创建新歌单'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              autofocus: true,
              decoration: const InputDecoration(
                hintText: '歌单名称',
                border: OutlineInputBorder(),
              ),
              maxLength: 30,
            ),
            const SizedBox(height: 8),
            TextField(
              controller: descController,
              decoration: const InputDecoration(
                hintText: '歌单描述（可选）',
                border: OutlineInputBorder(),
              ),
              maxLength: 100,
              maxLines: 2,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              nameController.dispose();
              descController.dispose();
              Navigator.pop(context);
            },
            child: const Text('取消'),
          ),
          ElevatedButton(
            onPressed: () async {
              final name = nameController.text.trim();
              if (name.isEmpty) return;

              final description = descController.text.trim();
              nameController.dispose();
              descController.dispose();
              Navigator.pop(context);

              try {
                await context.read<PlaylistProvider>().createPlaylist(
                      name,
                      description.isEmpty ? null : description,
                    );
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(AppStrings.playlistCreated),
                    ),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('创建失败: $e')),
                  );
                }
              }
            },
            child: const Text('创建'),
          ),
        ],
      ),
    );
  }
}

/// 歌单列表项
class _PlaylistTile extends StatelessWidget {
  /// 歌单数据
  final Playlist playlist;

  /// 点击回调
  final VoidCallback onTap;

  /// 长按回调
  final VoidCallback onLongPress;

  const _PlaylistTile({
    required this.playlist,
    required this.onTap,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              // 歌单封面
              _buildCover(context),
              const SizedBox(width: 12),

              // 歌单信息
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      playlist.name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${playlist.songs.length} 首歌曲',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),

              // 更多操作图标
              IconButton(
                icon: const Icon(Icons.more_vert, size: 20),
                onPressed: () => onLongPress(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 构建歌单封面
  Widget _buildCover(BuildContext context) {
    return Container(
      width: 60,
      height: 60,
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(8),
      ),
      clipBehavior: Clip.antiAlias,
      child: playlist.coverUrl != null && playlist.coverUrl!.isNotEmpty
          ? Image.network(
              playlist.coverUrl!,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return const Center(
                  child: Icon(Icons.queue_music, color: Colors.white, size: 28),
                );
              },
            )
          : const Center(
              child: Icon(Icons.queue_music, color: Colors.white, size: 28),
            ),
    );
  }
}
