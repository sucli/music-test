/// 应用常量
///
/// 定义应用中使用的各种常量，包括颜色、动画时长、
/// 文案字符串和数据库配置等。
library;

import 'package:flutter/material.dart';

/// 颜色常量
///
/// 定义浅色和深色主题下使用的颜色方案。
class AppColors {
  AppColors._();

  // ====== 品牌色 ======

  /// 主色调
  static const Color primary = Color(0xFF6C63FF);

  /// 主色调深色
  static const Color primaryDark = Color(0xFF4A42D0);

  /// 主色调浅色
  static const Color primaryLight = Color(0xFF9D97FF);

  /// 次要色
  static const Color secondary = Color(0xFFFF6584);

  // ====== 浅色主题 ======

  /// 浅色主题背景色
  static const Color backgroundLight = Colors.white;

  /// 浅色主题表面色
  static const Color surfaceLight = Color(0xFFF5F5F5);

  /// 浅色主题文本色
  static const Color textPrimaryLight = Color(0xFF212121);

  /// 浅色主题次要文本色
  static const Color textSecondaryLight = Color(0xFF757575);

  // ====== 深色主题 ======

  /// 深色主题背景色
  static const Color backgroundDark = Color(0xFF121212);

  /// 深色主题表面色
  static const Color surfaceDark = Color(0xFF1E1E1E);

  /// 深色主题卡片色
  static const Color cardDark = Color(0xFF2A2A2A);

  /// 深色主题文本色
  static const Color textPrimaryDark = Colors.white;

  /// 深色主题次要文本色
  static const Color textSecondaryDark = Colors.white54;

  // ====== 通用色 ======

  /// 错误色
  static const Color error = Color(0xFFE53935);

  /// 成功色
  static const Color success = Color(0xFF43A047);

  /// 警告色
  static const Color warning = Color(0xFFFFA726);

  /// 分割线色
  static const Color divider = Color(0xFFE0E0E0);

  /// 占位图色
  static const Color placeholder = Color(0xFFBDBDBD);
}

/// 动画时长常量
///
/// 定义应用中各种动画的时长。
class AppDurations {
  AppDurations._();

  /// 快速动画（如按钮点击反馈）
  static const int fast = 150;

  /// 普通动画（如页面过渡）
  static const int normal = 300;

  /// 慢速动画（如展开/收起）
  static const int slow = 500;

  /// 页面转场动画时长（毫秒）
  static const int pageTransition = 350;

  /// 播放器底部栏展开动画时长（毫秒）
  static const int playerExpand = 400;

  /// 播放进度条更新间隔（毫秒）
  static const int positionUpdateInterval = 200;

  /// 骨架屏动画时长（毫秒）
  static const int shimmer = 1500;

  /// 按钮防抖间隔（毫秒）
  static const int debounce = 300;
}

/// 字符串常量
///
/// 定义应用中使用的文本字符串，默认使用中文。
class AppStrings {
  AppStrings._();

  // ====== 应用信息 ======

  /// 应用名称
  static const String appName = 'Music Player';

  /// 应用描述
  static const String appDescription = '多音源音乐播放器';

  // ====== 播放模式 ======

  static const String playModeListLoop = '列表循环';
  static const String playModeSingleLoop = '单曲循环';
  static const String playModeRandom = '随机播放';
  static const String playModeSequential = '顺序播放';

  // ====== 默认文案 ======

  /// 空状态提示
  static const String emptyPlaylist = '还没有歌曲，快去搜索吧';
  static const String emptySearch = '输入关键词搜索歌曲';
  static const String emptyHistory = '暂无播放记录';
  static const String emptyLiked = '暂无喜欢的歌曲';

  /// 加载中提示
  static const String loading = '加载中...';
  static const String searching = '搜索中...';

  /// 错误提示
  static const String errorNetwork = '网络连接失败，请检查网络设置';
  static const String errorUnknown = '未知错误，请稍后重试';
  static const String errorPlayFailed = '播放失败，请尝试其他音源';

  /// 操作提示
  static const String addedToLiked = '已添加到喜欢';
  static const String removedFromLiked = '已取消喜欢';
  static const String addedToPlaylist = '已添加到歌单';
  static const String removedFromPlaylist = '已从歌单移除';
  static const String playlistCreated = '歌单创建成功';
  static const String playlistDeleted = '歌单已删除';

  // ====== 页面标题 ======

  static const String homePage = '发现';
  static const String searchPage = '搜索';
  static const String playlistPage = '歌单';
  static const String settingsPage = '设置';
  static const String playerPage = '正在播放';

  // ====== 设置项 ======

  static const String themeSetting = '主题设置';
  static const String themeMode = '主题模式';
  static const String accentColor = '强调色';
  static const String about = '关于';
  static const String version = '版本';
  static const String clearCache = '清除缓存';
}

/// 数据库常量
///
/// 定义数据库相关的常量。
class AppConstants {
  AppConstants._();

  /// 数据库名称
  static const String dbName = 'music_player.db';

  /// 数据库版本
  static const int dbVersion = 1;

  /// 最大播放历史记录数
  static const int maxHistoryCount = 100;

  /// 最大搜索历史记录数
  static const int maxSearchHistoryCount = 20;

  /// 搜索结果每页大小
  static const int searchPageSize = 30;

  /// 封面图占位图URL
  static const String placeholderCoverUrl = 'assets/images/placeholder_cover.png';

  /// 最小歌曲时长（用于过滤无效数据，毫秒）
  static const int minSongDuration = 30000;
}
