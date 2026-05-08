/// 歌曲列表项组件
///
/// 用于在歌曲列表中展示单首歌曲的信息，包括封面、标题、
/// 歌手和时长。支持显示索引、自定义尾部组件以及长按操作。
library;

import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:provider/provider.dart';

import '../models/song.dart';
import '../providers/player_provider.dart';
import '../providers/playlist_provider.dart';
import '../utils/constants.dart';
import '../utils/helpers.dart';

/// 歌曲列表项
///
/// 展示一行歌曲信息：左侧封面、中间标题+歌手、右侧时长。
/// 可选显示索引号、自定义尾部组件，支持点击和长按操作。
class SongListTile extends StatelessWidget {
  /// 歌曲数据
  final Song song;

  /// 点击回调
  final VoidCallback? onTap;

  /// 是否显示序号
  final bool showIndex;

  /// 序号值（当 showIndex 为 true 时使用）
  final int? index;

  /// 可选的尾部组件（如删除按钮、更多菜单等）
  final Widget? trailing;

  /// 所在歌曲列表（用于播放时设置播放列表）
  final List<Song>? playlist;

  const SongListTile({
    super.key,
    required this.song,
    this.onTap,
    this.showIndex = false,
    this.index,
    this.trailing,
    this.playlist,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final playerProvider = context.watch<PlayerProvider>();
    final isCurrentPlaying = playerProvider.currentSong?.id == song.id &&
        playerProvider.currentSong?.sourceId == song.sourceId;

    return InkWell(
      onTap: onTap ?? () => _playSong(context),
      onLongPress: () => _showActionSheet(context),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            // 序号或封面
            if (showIndex)
              SizedBox(
                width: 32,
                child: Center(
                  child: isCurrentPlaying
                      ? Icon(
                          Icons.equalizer,
                          color: AppColors.primary,
                          size: 18,
                        )
                      : Text(
                          '${(index ?? 0) + 1}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppColors.textSecondaryLight,
                          ),
                        ),
                ),
              )
            else
              _buildCover(context, isCurrentPlaying),
            const SizedBox(width: 12),
            // 歌曲信息
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    song.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight:
                          isCurrentPlaying ? FontWeight.w600 : FontWeight.w400,
                      color: isCurrentPlaying ? AppColors.primary : null,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    song.artist,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondaryLight,
                    ),
                  ),
                ],
              ),
            ),
            // 时长或尾部组件
            if (trailing != null)
              trailing!
            else
              Padding(
                padding: const EdgeInsets.only(left: 8),
                child: Text(
                  song.duration > 0
                      ? formatDuration(Duration(milliseconds: song.duration))
                      : '--:--',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondaryLight,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// 构建封面图
  Widget _buildCover(BuildContext context, bool isCurrentPlaying) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6),
        color: AppColors.surfaceLight,
      ),
      clipBehavior: Clip.antiAlias,
      child: _buildCoverContent(isCurrentPlaying),
    );
  }

  /// 构建封面内容（网络图或占位符）
  Widget _buildCoverContent(bool isCurrentPlaying) {
    if (song.coverUrl != null && song.coverUrl!.trim().isNotEmpty) {
      return CachedNetworkImage(
        imageUrl: song.coverUrl!,
        fit: BoxFit.cover,
        placeholder: (context, url) => _buildPlaceholder(),
        errorWidget: (context, url, error) => _buildPlaceholder(),
      );
    }
    return _buildPlaceholder();
  }

  /// 构建无封面时的占位图标
  Widget _buildPlaceholder() {
    return Container(
      color: AppColors.surfaceLight,
      child: const Icon(
        Icons.music_note,
        color: AppColors.placeholder,
        size: 24,
      ),
    );
  }

  /// 播放当前歌曲
  void _playSong(BuildContext context) {
    final player = context.read<PlayerProvider>();
    if (playlist != null && playlist!.isNotEmpty) {
      final songIndex = playlist!.indexWhere(
        (s) => s.id == song.id && s.sourceId == song.sourceId,
      );
      if (songIndex >= 0) {
        player.playFromPlaylist(playlist!, songIndex);
      } else {
        player.playSong(song);
      }
    } else {
      player.playSong(song);
    }
  }

  /// 显示长按操作菜单
  void _showActionSheet(BuildContext context) {
    final player = context.read<PlayerProvider>();
    final playlistProvider = context.read<PlaylistProvider>();
    final isLiked = player.isLiked(song.id);

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 歌曲信息头部
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    if (song.coverUrl != null && song.coverUrl!.isNotEmpty)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: CachedNetworkImage(
                          imageUrl: song.coverUrl!,
                          width: 40,
                          height: 40,
                          fit: BoxFit.cover,
                          errorWidget: (_, __, ___) => _buildPlaceholder(),
                        ),
                      )
                    else
                      _buildPlaceholder(),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            song.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          Text(
                            song.artist,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondaryLight,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              // 喜欢/取消喜欢
              ListTile(
                leading: Icon(
                  isLiked ? Icons.favorite : Icons.favorite_border,
                  color: isLiked ? AppColors.secondary : null,
                ),
                title: Text(isLiked ? '取消喜欢' : '喜欢'),
                onTap: () {
                  player.toggleLike(song.id);
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        isLiked ? AppStrings.removedFromLiked : AppStrings.addedToLiked,
                      ),
                      duration: const Duration(seconds: 1),
                    ),
                  );
                },
              ),
              // 添加到歌单
              ListTile(
                leading: const Icon(Icons.playlist_add),
                title: const Text('添加到歌单'),
                onTap: () {
                  Navigator.pop(ctx);
                  _showPlaylistSelector(context);
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  /// 显示歌单选择器
  void _showPlaylistSelector(BuildContext context) {
    final playlistProvider = context.read<PlaylistProvider>();
    final playlists = playlistProvider.playlists;

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  '选择歌单',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ),
              const Divider(height: 1),
              if (playlists.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    '暂无歌单，请先创建歌单',
                    style: TextStyle(color: AppColors.textSecondaryLight),
                  ),
                )
              else
                Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: playlists.length,
                    itemBuilder: (ctx, index) {
                      final pl = playlists[index];
                      return ListTile(
                        leading: const Icon(Icons.queue_music),
                        title: Text(pl.name),
                        subtitle: Text('${pl.songs.length} 首歌曲'),
                        onTap: () {
                          playlistProvider.addSongToPlaylist(pl.id, song);
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                '已添加到「${pl.name}」',
                              ),
                              duration: const Duration(seconds: 1),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }
}
