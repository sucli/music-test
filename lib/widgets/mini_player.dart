/// 迷你播放器组件
///
/// 底部迷你播放栏，在有歌曲播放时显示。展示当前播放歌曲的
/// 封面、标题、歌手、播放/暂停按钮和下一首按钮。
/// 点击可展开到全屏播放页面。
library;

import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:provider/provider.dart';

import '../providers/player_provider.dart';
import '../utils/constants.dart';
import '../utils/helpers.dart';

/// 迷你播放器
///
/// 固定在底部的迷你播放控制栏，包含：
/// - 当前歌曲封面（小尺寸）
/// - 歌曲标题和歌手
/// - 播放/暂停按钮
/// - 下一首按钮
///
/// 从 [PlayerProvider] 读取播放状态，有歌曲时滑入显示，
/// 点击后跳转到全屏播放页面。
class MiniPlayer extends StatelessWidget {
  /// 点击展开到全屏播放页的回调
  final VoidCallback? onTap;

  const MiniPlayer({super.key, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Consumer<PlayerProvider>(
      builder: (context, player, _) {
        final currentSong = player.currentSong;
        if (currentSong == null) {
          return const SizedBox.shrink();
        }

        return AnimatedSlide(
          offset: Offset.zero,
          duration: const Duration(milliseconds: AppDurations.normal),
          curve: Curves.easeOutCubic,
          child: GestureDetector(
            onTap: onTap,
            child: Container(
              height: 64,
              decoration: BoxDecoration(
                color: Theme.of(context).brightness == Brightness.dark
                    ? AppColors.surfaceDark
                    : Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.08),
                    blurRadius: 8,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: Column(
                children: [
                  // 进度条指示
                  LinearProgressIndicator(
                    value: player.progress,
                    minHeight: 2,
                    backgroundColor: AppColors.divider,
                    valueColor:
                        AlwaysStoppedAnimation<Color>(AppColors.primary),
                  ),
                  // 主内容
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Row(
                        children: [
                          // 封面
                          _buildCover(currentSong.coverUrl),
                          const SizedBox(width: 12),
                          // 歌曲信息
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  currentSong.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  currentSong.artist,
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
                          // 播放/暂停按钮
                          IconButton(
                            icon: Icon(
                              player.isPlaying
                                  ? Icons.pause_rounded
                                  : Icons.play_arrow_rounded,
                              size: 32,
                            ),
                            color: AppColors.primary,
                            onPressed: () => player.togglePlay(),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(
                              minWidth: 40,
                              minHeight: 40,
                            ),
                          ),
                          // 下一首按钮
                          IconButton(
                            icon: const Icon(
                              Icons.skip_next_rounded,
                              size: 28,
                            ),
                            onPressed: () => player.next(),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(
                              minWidth: 40,
                              minHeight: 40,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  /// 构建迷你封面图
  Widget _buildCover(String? coverUrl) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        color: AppColors.surfaceLight,
      ),
      clipBehavior: Clip.antiAlias,
      child: (coverUrl != null && coverUrl.trim().isNotEmpty)
          ? CachedNetworkImage(
              imageUrl: coverUrl,
              fit: BoxFit.cover,
              placeholder: (_, __) => _buildPlaceholder(),
              errorWidget: (_, __, ___) => _buildPlaceholder(),
            )
          : _buildPlaceholder(),
    );
  }

  /// 封面占位符
  Widget _buildPlaceholder() {
    return Container(
      color: AppColors.surfaceLight,
      child: const Icon(
        Icons.music_note,
        color: AppColors.placeholder,
        size: 22,
      ),
    );
  }
}
