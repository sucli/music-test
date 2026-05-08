/// 歌词同步显示视图
///
/// 提供逐行同步滚动的歌词展示功能，支持：
/// - 自动滚动到当前播放位置对应的歌词行
/// - 当前行高亮显示（较大字号、主题色）
/// - 已播放行变暗、未播放行正常显示
/// - 用户手动滚动时暂停自动滚动，3秒后恢复
/// - 歌词翻译文本的额外显示
/// - 无歌词时的占位提示
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/lyric_line.dart';
import '../providers/player_provider.dart';
import '../utils/constants.dart';

/// 歌词同步显示视图组件
///
/// 根据 [lrcContent] 解析 LRC 格式歌词，并根据
/// [PlayerProvider] 的播放位置自动滚动到对应行。
///
/// 用法示例：
/// ```dart
/// LyricView(lrcContent: song.lyric)
/// ```
class LyricView extends StatefulWidget {
  /// LRC 格式的歌词内容字符串
  final String? lrcContent;

  const LyricView({super.key, this.lrcContent});

  @override
  State<LyricView> createState() => _LyricViewState();
}

class _LyricViewState extends State<LyricView> {
  /// 滚动控制器
  final ScrollController _scrollController = ScrollController();

  /// 解析后的歌词行列表
  List<LyricLine> _lyrics = [];

  /// 当前高亮的歌词行索引
  int _currentLineIndex = -1;

  /// 标记用户是否手动滚动中
  bool _userScrolling = false;

  /// 自动滚动恢复定时器
  Timer? _resumeTimer;

  /// 记录上一次的歌曲ID，用于检测歌曲切换
  String? _lastSongId;

  /// 每行歌词的估算高度（主文本 + 翻译 + 上下间距）
  static const double _estimatedLineHeight = 70.0;

  /// 列表顶部/底部的内边距，确保当前行可以居中
  static const double _verticalPadding = 200.0;

  @override
  void initState() {
    super.initState();
    _parseLyrics(widget.lrcContent);

    // 监听用户滚动，暂停/恢复自动滚动
    _scrollController.addListener(_onScroll);
  }

  @override
  void didUpdateWidget(LyricView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.lrcContent != widget.lrcContent) {
      _parseLyrics(widget.lrcContent);
      _currentLineIndex = -1;
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _resumeTimer?.cancel();
    super.dispose();
  }

  /// 解析 LRC 歌词内容
  void _parseLyrics(String? lrcContent) {
    if (lrcContent == null || lrcContent.trim().isEmpty) {
      _lyrics = [];
    } else {
      _lyrics = LyricLine.parse(lrcContent);
    }
  }

  /// 监听滚动事件，判断是否为用户手动滚动
  void _onScroll() {
    // 由 Programmatic scroll 引起的滚动不处理
    // 这里通过监听用户交互来判断
  }

  /// 用户开始拖动滚动时调用
  void _onUserScrollStart() {
    setState(() {
      _userScrolling = true;
    });
    // 取消之前的恢复定时器
    _resumeTimer?.cancel();
  }

  /// 用户停止拖动后，3秒恢复自动滚动
  void _onUserScrollEnd() {
    _resumeTimer?.cancel();
    _resumeTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) {
        setState(() {
          _userScrolling = false;
        });
      }
    });
  }

  /// 根据当前播放位置计算对应的歌词行索引
  int _findCurrentLineIndex(Duration position) {
    if (_lyrics.isEmpty) return -1;

    // 从后往前找第一个时间 <= 当前位置的行
    for (int i = _lyrics.length - 1; i >= 0; i--) {
      if (position >= _lyrics[i].time) {
        return i;
      }
    }
    return -1;
  }

  /// 平滑滚动到指定索引的歌词行
  void _scrollToLine(int index) {
    if (index < 0 || !_scrollController.hasClients) return;

    // 计算目标偏移量，使当前行大致居中
    final targetOffset = index * _estimatedLineHeight;

    // 平滑动画滚动
    _scrollController.animateTo(
      targetOffset,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  /// 根据播放位置更新高亮行并滚动
  void _updateCurrentLine(Duration position) {
    final newIndex = _findCurrentLineIndex(position);
    if (newIndex != _currentLineIndex && newIndex >= 0) {
      setState(() {
        _currentLineIndex = newIndex;
      });
      // 仅在非用户滚动时自动滚动
      if (!_userScrolling) {
        _scrollToLine(newIndex);
      }
    } else if (newIndex < 0 && _currentLineIndex != -1) {
      setState(() {
        _currentLineIndex = -1;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerProvider>();
    final position = player.position;

    // 同步更新当前行
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _updateCurrentLine(position);
    });

    // 无歌词时显示占位
    if (_lyrics.isEmpty) {
      return _buildEmptyView();
    }

    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        // 检测用户交互式滚动（拖动 fling 等）
        if (notification is ScrollStartNotification &&
            notification.dragDetails != null) {
          _onUserScrollStart();
        } else if (notification is ScrollEndNotification &&
            notification.dragDetails == null) {
          // 滚动停止后延迟恢复
          Future.delayed(const Duration(milliseconds: 200), () {
            if (mounted && !_userScrolling) return;
            _onUserScrollEnd();
          });
        } else if (notification is ScrollUpdateNotification &&
            notification.dragDetails != null) {
          // 持续更新中
          _onUserScrollStart();
        }
        return false;
      },
      child: ListView.builder(
        controller: _scrollController,
        padding: const EdgeInsets.symmetric(vertical: _verticalPadding),
        itemCount: _lyrics.length,
        itemBuilder: (context, index) {
          final lyric = _lyrics[index];
          final isCurrent = index == _currentLineIndex;
          final isPast = _currentLineIndex >= 0 && index < _currentLineIndex;

          return _buildLyricLine(lyric, isCurrent, isPast);
        },
      ),
    );
  }

  /// 构建无歌词占位视图
  Widget _buildEmptyView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.lyrics_outlined,
            size: 48,
            color: Colors.white.withOpacity(0.3),
          ),
          const SizedBox(height: 16),
          Text(
            '暂无歌词',
            style: TextStyle(
              color: Colors.white.withOpacity(0.5),
              fontSize: 16,
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }

  /// 构建单行歌词
  ///
  /// 根据 [isCurrent] 和 [isPast] 状态应用不同的样式。
  Widget _buildLyricLine(LyricLine lyric, bool isCurrent, bool isPast) {
    // 基础文字颜色：当前行主题色，已播放行半透明，未播放行70%白
    final Color mainColor;
    if (isCurrent) {
      mainColor = AppColors.primaryLight;
    } else if (isPast) {
      mainColor = Colors.white.withOpacity(0.35);
    } else {
      mainColor = Colors.white.withOpacity(0.7);
    }

    // 翻译文字颜色：比主文字更淡
    final Color translationColor = isCurrent
        ? Colors.white.withOpacity(0.6)
        : Colors.white.withOpacity(0.25);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeInOut,
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 主歌词文本
          AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 250),
            style: TextStyle(
              color: mainColor,
              fontSize: isCurrent ? 20 : 16,
              fontWeight: isCurrent ? FontWeight.w600 : FontWeight.w400,
              height: 1.5,
              letterSpacing: 0.5,
            ),
            textAlign: TextAlign.center,
            child: Text(
              lyric.text.isNotEmpty ? lyric.text : '···',
              textAlign: TextAlign.center,
            ),
          ),

          // 翻译文本（如果存在）
          if (lyric.translation != null && lyric.translation!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 250),
                style: TextStyle(
                  color: translationColor,
                  fontSize: isCurrent ? 14 : 12,
                  fontWeight: FontWeight.w300,
                  height: 1.4,
                ),
                textAlign: TextAlign.center,
                child: Text(
                  lyric.translation!,
                  textAlign: TextAlign.center,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
