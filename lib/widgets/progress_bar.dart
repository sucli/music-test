/// 播放进度条组件
///
/// 可拖拽的水平进度条，显示当前播放位置和总时长。
/// 支持自定义颜色，从 PlayerProvider 读取播放状态。
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/player_provider.dart';
import '../utils/constants.dart';
import '../utils/helpers.dart';

/// 音乐播放进度条
///
/// 显示歌曲播放进度的水平进度条，左侧显示当前位置时间，
/// 右侧显示总时长。支持拖拽跳转播放位置。
///
/// 可通过 [activeColor]、[inactiveColor]、[thumbColor]
/// 自定义颜色。
class MusicProgressBar extends StatefulWidget {
  /// 已播放部分的颜色
  final Color? activeColor;

  /// 未播放部分的颜色
  final Color? inactiveColor;

  /// 拖拽手柄颜色
  final Color? thumbColor;

  /// 进度条高度
  final double height;

  /// 是否只读（禁止拖拽）
  final bool readOnly;

  const MusicProgressBar({
    super.key,
    this.activeColor,
    this.inactiveColor,
    this.thumbColor,
    this.height = 4.0,
    this.readOnly = false,
  });

  @override
  State<MusicProgressBar> createState() => _MusicProgressBarState();
}

class _MusicProgressBarState extends State<MusicProgressBar> {
  bool _isDragging = false;
  double _dragValue = 0.0;

  @override
  Widget build(BuildContext context) {
    return Consumer<PlayerProvider>(
      builder: (context, player, _) {
        final duration = player.duration;
        final position = player.position;
        final progress = player.progress;

        final activeColor = widget.activeColor ?? AppColors.primary;
        final inactiveColor =
            widget.inactiveColor ?? AppColors.divider;

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 进度条
            SliderTheme(
              data: SliderThemeData(
                trackHeight: widget.height,
                thumbShape: const RoundSliderThumbShape(
                  enabledThumbRadius: 6,
                ),
                overlayShape: const RoundSliderOverlayShape(
                  overlayRadius: 14,
                ),
                activeTrackColor: activeColor,
                inactiveTrackColor: inactiveColor,
                thumbColor: widget.thumbColor ?? activeColor,
                overlayColor: activeColor.withOpacity(0.15),
                overlayStrokeWidth: 0,
              ),
              child: Slider(
                value: _isDragging
                    ? _dragValue.clamp(0.0, 1.0)
                    : progress,
                onChangeStart: widget.readOnly
                    ? null
                    : (value) {
                        setState(() {
                          _isDragging = true;
                          _dragValue = value;
                        });
                      },
                onChanged: widget.readOnly
                    ? null
                    : (value) {
                        setState(() {
                          _dragValue = value;
                        });
                      },
                onChangeEnd: widget.readOnly
                    ? null
                    : (value) {
                        setState(() {
                          _isDragging = false;
                        });
                        // 计算跳转位置
                        final seekPosition = Duration(
                          milliseconds:
                              (value * duration.inMilliseconds).round(),
                        );
                        player.seek(seekPosition);
                      },
              ),
            ),
            // 时间标签
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    formatDuration(
                      _isDragging
                          ? Duration(
                              milliseconds:
                                  (_dragValue * duration.inMilliseconds).round(),
                            )
                          : position,
                    ),
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondaryLight,
                    ),
                  ),
                  Text(
                    formatDuration(duration),
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondaryLight,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

/// 简版进度条（仅进度条，无时间标签）
///
/// 用于迷你播放器等空间有限的场景。
class SimpleProgressBar extends StatelessWidget {
  /// 已播放部分的颜色
  final Color? activeColor;

  /// 进度条高度
  final double height;

  const SimpleProgressBar({
    super.key,
    this.activeColor,
    this.height = 2.0,
  });

  @override
  Widget build(BuildContext context) {
    return Consumer<PlayerProvider>(
      builder: (context, player, _) {
        return LinearProgressIndicator(
          value: player.progress,
          minHeight: height,
          backgroundColor: AppColors.divider,
          valueColor: AlwaysStoppedAnimation<Color>(
            activeColor ?? AppColors.primary,
          ),
        );
      },
    );
  }
}
