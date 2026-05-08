/// 主页
///
/// 应用的主页面，包含底部导航栏和四个标签页：
/// 发现、歌单、搜索、设置。
/// 使用 IndexedStack 保持各页面状态。
/// 集成 MiniPlayer 在底部导航栏上方显示当前播放信息。
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/player_provider.dart';
import '../../providers/search_provider.dart';
import '../../providers/playlist_provider.dart';
import '../../providers/theme_provider.dart';
import '../../utils/constants.dart';
import '../../widgets/mini_player.dart';
import 'discover_tab.dart';
import 'playlist_tab.dart';
import '../search/search_page.dart';
import '../settings/settings_page.dart';

/// 主页面
///
/// 使用 StatefulWidget 在初始化时加载各 Provider 数据。
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  /// 当前选中的底部导航索引
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    // 在首帧后初始化各 Provider，避免在 build 期间调用
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initProviders();
    });
  }

  /// 初始化各 Provider
  ///
  /// 依次初始化播放器、搜索、歌单、主题等状态管理器。
  void _initProviders() {
    final player = context.read<PlayerProvider>();
    final search = context.read<SearchProvider>();
    final playlist = context.read<PlaylistProvider>();
    final theme = context.read<ThemeProvider>();

    player.init();
    search.init();
    playlist.init();
    theme.init();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      /// 顶部导航栏，显示应用名称
      appBar: AppBar(
        centerTitle: true,
        title: const Text(
          AppStrings.appName,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        elevation: 0,
      ),

      /// 主体内容区域，使用 IndexedStack 保持页面状态
      body: Column(
        children: [
          // 页面内容
          Expanded(
            child: IndexedStack(
              index: _currentIndex,
              children: const [
                DiscoverTab(),
                PlaylistTab(),
                SearchPage(),
                SettingsPage(),
              ],
            ),
          ),

          // MiniPlayer，在导航栏上方显示
          const MiniPlayer(),
        ],
      ),

      /// 底部导航栏
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        type: BottomNavigationBarType.fixed,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: Colors.grey,
        selectedFontSize: 12,
        unselectedFontSize: 12,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.explore_outlined),
            activeIcon: Icon(Icons.explore),
            label: '发现',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.queue_music_outlined),
            activeIcon: Icon(Icons.queue_music),
            label: '歌单',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.search_outlined),
            activeIcon: Icon(Icons.search),
            label: '搜索',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings_outlined),
            activeIcon: Icon(Icons.settings),
            label: '设置',
          ),
        ],
      ),
    );
  }
}
