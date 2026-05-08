/// 音乐播放器 - 主入口
///
/// 一个跨端音乐播放器应用，支持插件化音源架构。
/// 使用 Flutter + Provider 状态管理 + just_audio 音频引擎。
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/player_provider.dart';
import 'providers/search_provider.dart';
import 'providers/playlist_provider.dart';
import 'providers/theme_provider.dart';
import 'screens/home/home_page.dart';
import 'plugins/plugin_manager.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  PluginManager().registerDefaultPlugins();
  runApp(const MusicPlayerApp());
}

/// 音乐播放器应用根组件
class MusicPlayerApp extends StatelessWidget {
  const MusicPlayerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()..init()),
        ChangeNotifierProvider(create: (_) => PlayerProvider()..init()),
        ChangeNotifierProvider(create: (_) => SearchProvider()..init()),
        ChangeNotifierProvider(create: (_) => PlaylistProvider()..init()),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, child) {
          return MaterialApp(
            title: 'Music Player',
            debugShowCheckedModeBanner: false,
            theme: themeProvider.lightTheme,
            darkTheme: themeProvider.darkTheme,
            themeMode: themeProvider.themeMode,
            home: const HomePage(),
          );
        },
      ),
    );
  }
}
