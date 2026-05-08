/// 全屏播放器页面
///
/// 展示当前播放歌曲的详细信息，包括：
/// - 大尺寸专辑封面（播放时旋转动画）
/// - 歌曲标题和歌手名
/// - 播放进度条和时间显示
/// - 播放控制按钮（上一首/播放暂停/下一首）
/// - 播放模式切换、喜欢按钮、播放队列
/// - 从封面提取颜色的渐变背景
/// - 下滑关闭手势
library;

import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/player_provider.dart';
import '../../models/song.dart';
import '../../services/audio_service.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';
import '../../widgets/lyric_view.dart';

/// 全屏播放器页面
class PlayerPage extends StatefulWidget {
  const PlayerPage({super.key});

  @override
  State<PlayerPage> createState() => _PlayerPageState();
}

class _PlayerPageState extends State<PlayerPage> with SingleTickerProviderStateMixin {
  /// 封面旋转动画控制器
  late AnimationController _rotationController;

  /// 是否显示歌词
  bool _showLyrics = false;

  @override
  void initState() {
    super.initState();
    // 初始化旋转动画控制器，完整旋转需要30秒
    _rotationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 30),
    );
  }

  @override
  void dispose() {
    _rotationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerProvider>();
    final song = player.currentSong;
    final isPlaying = player.isPlaying;

    // 根据播放状态控制旋转动画
    if (isPlaying && !_rotationController.isAnimating) {
      _rotationController.repeat();
    } else if (!isPlaying && _rotationController.isAnimating) {
      _rotationController.stop();
    }

    return Scaffold(
      body: GestureDetector(
        // 下滑关闭
        onVerticalDragEnd: (details) {
          if (details.primaryVelocity != null && details.primaryVelocity! > 300) {
            Navigator.pop(context);
          }
        },
        child: Container(
          // 渐变背景
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                _getDominantColor(song).withOpacity(0.9),
                _getDominantColor(song).withOpacity(0.5),
                Colors.black87,
                Colors.black,
              ],
              stops: const [0.0, 0.3, 0.7, 1.0],
            ),
          ),
          child: SafeArea(
            child: Column(
              children: [
                // ====== 顶部操作栏 ======
                _buildTopBar(context),

                // ====== 中间内容区域（可滚动） ======
                Expanded(
                  child: _showLyrics
                      ? _buildLyricView(player)
                      : _buildMainContent(song, isPlaying),
                ),

                // ====== 底部控制区域 ======
                _buildControlArea(context, player),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// 获取封面主色调（简化版，使用固定颜色）
  ///
  /// 实际项目中可使用 PaletteGenerator 从图片提取主色。
  Color _getDominantColor(Song? song) {
    // 简化处理：根据歌曲来源返回不同色调
    if (song == null) return Colors.deepPurple;
    // 实际项目中使用 PaletteGenerator：
    // final palette = await PaletteGenerator.fromImageProvider(
    //   NetworkImage(song.coverUrl ?? ''),
    // );
    // return palette.dominantColor?.color ?? Colors.deepPurple;
    return Colors.deepPurple;
  }

  /// 构建顶部操作栏
  Widget _buildTopBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Row(
        children: [
          // 关闭按钮（下滑关闭）
          IconButton(
            icon: const Icon(
              Icons.keyboard_arrow_down,
              color: Colors.white,
              size: 32,
            ),
            onPressed: () => Navigator.pop(context),
          ),

          // 歌曲信息标题
          const Expanded(
            child: Text(
              '正在播放',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),

          // 更多操作按钮
          IconButton(
            icon: const Icon(
              Icons.more_vert,
              color: Colors.white,
            ),
            onPressed: () {
              // TODO: 显示更多操作菜单
            },
          ),
        ],
      ),
    );
  }

  /// 构建主要内容区域（封面 + 歌曲信息）
  Widget _buildMainContent(Song? song, bool isPlaying) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Spacer(flex: 2),

        // ====== 专辑封面（旋转动画） ======
        _buildAlbumCover(song, isPlaying),

        const Spacer(flex: 2),

        // ====== 歌曲标题和歌手 ======
        _buildSongInfo(song),

        const Spacer(flex: 1),
      ],
    );
  }

  /// 构建专辑封面（带旋转动画）
  Widget _buildAlbumCover(Song? song, bool isPlaying) {
    return AnimatedBuilder(
      animation: _rotationController,
      builder: (context, child) {
        return Transform.rotate(
          angle: _rotationController.value * 2 * 3.141592653589793,
          child: child,
        );
      },
      child: Container(
        width: MediaQuery.of(context).size.width * 0.65,
        height: MediaQuery.of(context).size.width * 0.65,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.4),
              blurRadius: 30,
              spreadRadius: 5,
              offset: const Offset(0, 10),
            ),
          ],
          image: song?.coverUrl != null && song!.coverUrl!.isNotEmpty
              ? DecorationImage(
                  image: NetworkImage(song.coverUrl!),
                  fit: BoxFit.cover,
                )
              : null,
        ),
        child: song?.coverUrl == null || song!.coverUrl!.isEmpty
            ? Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppColors.primaryLight,
                      AppColors.primary,
                      AppColors.primaryDark,
                    ],
                  ),
                ),
                child: const Center(
                  child: Icon(
                    Icons.music_note,
                    color: Colors.white,
                    size: 80,
                  ),
                ),
              )
            : null,
      ),
    );
  }

  /// 构建歌曲信息（标题、歌手）
  Widget _buildSongInfo(Song? song) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40),
      child: Column(
        children: [
          // 歌曲标题
          Text(
            song?.name ?? '未播放',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),

          // 歌手名称
          Text(
            song?.artist ?? '未知歌手',
            style: TextStyle(
              color: Colors.white.withOpacity(0.7),
              fontSize: 15,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  /// 构建歌词视图
  ///
  /// 使用 LyricView 组件展示同步滚动歌词，
  /// 根据当前播放位置自动滚动并高亮当前行。
  Widget _buildLyricView(PlayerProvider player) {
    final lrcContent = player.currentSong?.lyric;
    return LyricView(lrcContent: lrcContent);
  }

  /// 构建底部控制区域
  Widget _buildControlArea(BuildContext context, PlayerProvider player) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
      child: Column(
        children: [
          // ====== 播放进度条 ======
          _buildProgressBar(player),

          const SizedBox(height: 16),

          // ====== 功能按钮行 ======
          _buildActionButtons(context, player),

          const SizedBox(height: 16),

          // ====== 播放控制按钮 ======
          _buildPlayControls(player),

          const SizedBox(height: 12),
        ],
      ),
    );
  }

  /// 构建播放进度条
  Widget _buildProgressBar(PlayerProvider player) {
    return Column(
      children: [
        SliderTheme(
          data: SliderThemeData(
            trackHeight: 3,
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
            overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
            activeTrackColor: Colors.white,
            inactiveTrackColor: Colors.white24,
            thumbColor: Colors.white,
            overlayColor: Colors.white12,
          ),
          child: Slider(
            value: player.progress,
            onChanged: (value) {
              final position = Duration(
                milliseconds: (value * player.duration.inMilliseconds).round(),
              );
              player.seek(position);
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                formatDuration(player.position),
                style: TextStyle(
                  color: Colors.white.withOpacity(0.7),
                  fontSize: 12,
                ),
              ),
              Text(
                formatDuration(player.duration),
                style: TextStyle(
                  color: Colors.white.withOpacity(0.7),
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// 构建功能按钮行（播放模式、喜欢、歌词、队列）
  Widget _buildActionButtons(BuildContext context, PlayerProvider player) {
    final currentSong = player.currentSong;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        // 播放模式切换
        IconButton(
          icon: Icon(
            _getPlayModeIcon(player.playMode),
            color: Colors.white70,
            size: 24,
          ),
          onPressed: () {
            player.togglePlayMode();
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(player.playModeLabel),
                duration: const Duration(seconds: 1),
              ),
            );
          },
        ),

        // 喜欢按钮
        IconButton(
          icon: Icon(
            currentSong != null && player.likedSongIds.contains(currentSong.id)
                ? Icons.favorite
                : Icons.favorite_border,
            color: currentSong != null && player.likedSongIds.contains(currentSong.id)
                ? AppColors.secondary
                : Colors.white70,
            size: 24,
          ),
          onPressed: () {
            if (currentSong != null) {
              player.toggleLike(currentSong.id);
            }
          },
        ),

        // 歌词显示切换
        IconButton(
          icon: Icon(
            Icons.lyrics_outlined,
            color: _showLyrics ? Colors.white : Colors.white70,
            size: 24,
          ),
          onPressed: () {
            setState(() {
              _showLyrics = !_showLyrics;
            });
          },
        ),

        // 播放队列
        IconButton(
          icon: const Icon(
            Icons.queue_music,
            color: Colors.white70,
            size: 24,
          ),
          onPressed: () {
            _showPlayQueue(context, player);
          },
        ),
      ],
    );
  }

  /// 获取播放模式对应图标
  IconData _getPlayModeIcon(PlayMode mode) {
    switch (mode) {
      case PlayMode.listLoop:
        return Icons.repeat;
      case PlayMode.singleLoop:
        return Icons.repeat_one;
      case PlayMode.random:
        return Icons.shuffle;
      case PlayMode.sequential:
        return Icons.arrow_forward;
    }
  }

  /// 构建播放控制按钮（上一首/播放暂停/下一首）
  Widget _buildPlayControls(PlayerProvider player) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // 上一首
        IconButton(
          icon: const Icon(
            Icons.skip_previous_rounded,
            color: Colors.white,
            size: 36,
          ),
          onPressed: () => player.previous(),
        ),

        const SizedBox(width: 24),

        // 播放/暂停（大按钮）
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.2),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: IconButton(
            icon: Icon(
              player.isPlaying
                  ? Icons.pause_rounded
                  : Icons.play_arrow_rounded,
              color: Colors.black87,
              size: 36,
            ),
            onPressed: () => player.togglePlay(),
          ),
        ),

        const SizedBox(width: 24),

        // 下一首
        IconButton(
          icon: const Icon(
            Icons.skip_next_rounded,
            color: Colors.white,
            size: 36,
          ),
          onPressed: () => player.next(),
        ),
      ],
    );
  }

  /// 显示播放队列底部弹窗
  void _showPlayQueue(BuildContext context, PlayerProvider player) {
    final playlist = player.playlist;
    final currentSong = player.currentSong;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.5,
          maxChildSize: 0.8,
          minChildSize: 0.3,
          builder: (context, scrollController) {
            return Container(
              decoration: BoxDecoration(
                color: Theme.of(context).scaffoldBackgroundColor,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(20),
                ),
              ),
              child: Column(
                children: [
                  // 拖动指示器
                  Container(
                    margin: const EdgeInsets.only(top: 12),
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),

                  // 标题
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '播放队列 (${playlist.length})',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          player.playModeLabel,
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // 歌曲列表
                  Expanded(
                    child: ListView.builder(
                      controller: scrollController,
                      itemCount: playlist.length,
                      itemBuilder: (context, index) {
                        final song = playlist[index];
                        final isCurrent = song.id == currentSong?.id;

                        return ListTile(
                          leading: Icon(
                            isCurrent ? Icons.volume_up : null,
                            color: AppColors.primary,
                          ),
                          title: Text(
                            song.name,
                            style: TextStyle(
                              color: isCurrent ? AppColors.primary : null,
                              fontWeight:
                                  isCurrent ? FontWeight.bold : FontWeight.normal,
                            ),
                          ),
                          subtitle: Text(song.artist),
                          trailing: Text(
                            formatDuration(Duration(milliseconds: song.duration)),
                            style: TextStyle(
                              color: Colors.grey[500],
                              fontSize: 12,
                            ),
                          ),
                          onTap: () {
                            player.playFromPlaylist(playlist, index);
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}


