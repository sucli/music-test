/// 歌单头部组件
///
/// 展示歌单的封面、名称、描述、歌曲数量和播放全部按钮。
/// 封面图带有渐变遮罩效果。
library;

import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../models/playlist.dart';
import '../utils/constants.dart';
import '../utils/helpers.dart';

/// 歌单头部
///
/// 展示歌单详情页顶部信息，包含：
/// - 大尺寸封面图，带渐变遮罩
/// - 歌单名称
/// - 歌单描述
/// - 歌曲数量
/// - 播放全部按钮
class PlaylistHeader extends StatelessWidget {
  /// 歌单数据
  final Playlist playlist;

  /// 播放全部回调
  final VoidCallback? onPlayAll;

  /// 封面图高度
  final double coverHeight;

  const PlaylistHeader({
    super.key,
    required this.playlist,
    this.onPlayAll,
    this.coverHeight = 220,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final screenWidth = MediaQuery.of(context).size.width;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 封面区域（带渐变遮罩）
        SizedBox(
          height: coverHeight,
          width: screenWidth,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // 封面图
              _buildCoverImage(),
              // 渐变遮罩
              _buildGradientOverlay(),
              // 歌单信息（底部）
              Positioned(
                left: 16,
                right: 16,
                bottom: 16,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 歌单名称
                    Text(
                      playlist.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        shadows: [
                          Shadow(
                            blurRadius: 8,
                            color: Colors.black54,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                    ),
                    if (playlist.description != null &&
                        playlist.description!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        playlist.description!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.white.withOpacity(0.85),
                          shadows: const [
                            Shadow(
                              blurRadius: 6,
                              color: Colors.black38,
                              offset: Offset(0, 1),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        // 信息栏
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              // 歌曲数量
              Icon(
                Icons.music_note,
                size: 18,
                color: AppColors.textSecondaryLight,
              ),
              const SizedBox(width: 4),
              Text(
                '${playlist.songs.length} 首歌曲',
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondaryLight,
                ),
              ),
              const Spacer(),
              // 播放全部按钮
              if (playlist.songs.isNotEmpty)
                ElevatedButton.icon(
                  onPressed: onPlayAll,
                  icon: const Icon(Icons.play_arrow_rounded, size: 20),
                  label: const Text('播放全部'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 8,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    elevation: 2,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  /// 构建封面图
  Widget _buildCoverImage() {
    final coverUrl = playlist.coverUrl;
    if (coverUrl != null && coverUrl.trim().isNotEmpty) {
      return CachedNetworkImage(
        imageUrl: coverUrl,
        fit: BoxFit.cover,
        placeholder: (_, __) => _buildCoverPlaceholder(),
        errorWidget: (_, __, ___) => _buildCoverPlaceholder(),
      );
    }
    return _buildCoverPlaceholder();
  }

  /// 封面占位符
  Widget _buildCoverPlaceholder() {
    return Container(
      color: AppColors.primaryDark,
      child: const Center(
        child: Icon(
          Icons.queue_music,
          color: Colors.white38,
          size: 64,
        ),
      ),
    );
  }

  /// 构建渐变遮罩层
  Widget _buildGradientOverlay() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.transparent,
            Colors.black.withOpacity(0.3),
            Colors.black.withOpacity(0.7),
          ],
          stops: const [0.0, 0.5, 1.0],
        ),
      ),
    );
  }
}
