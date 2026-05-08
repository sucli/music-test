# Music Player - 跨端音乐播放器

基于 Flutter 的跨平台音乐播放器，采用插件化音源架构。

## 技术栈

- **框架**: Flutter (Dart)
- **状态管理**: Provider
- **音频引擎**: just_audio + audio_session
- **网络请求**: Dio
- **本地存储**: SQLite (sqflite) + SharedPreferences
- **图片缓存**: cached_network_image

## 项目结构

```
lib/
├── main.dart                    # 应用入口
├── models/                      # 数据模型
│   ├── song.dart                # 歌曲模型
│   ├── playlist.dart            # 歌单模型
│   ├── lyric_line.dart          # 歌词行模型
│   ├── search_result.dart       # 搜索结果模型
│   └── source_config.dart       # 音源配置模型
├── plugins/                     # 插件化音源
│   ├── music_source_plugin.dart # 音源插件接口
│   ├── plugin_manager.dart      # 插件管理器
│   ├── netease_plugin.dart      # 网易云音乐（学习研究用）
│   └── jamendo_plugin.dart      # Jamendo（CC免费音乐）
├── services/                    # 服务层
│   ├── audio_service.dart       # 音频播放服务
│   └── storage_service.dart     # 本地存储服务
├── providers/                   # 状态管理
│   ├── player_provider.dart     # 播放器状态
│   ├── search_provider.dart     # 搜索状态
│   ├── playlist_provider.dart   # 歌单状态
│   └── theme_provider.dart      # 主题状态
├── screens/                     # 页面
│   ├── home/
│   │   ├── home_page.dart       # 主页（底部导航）
│   │   ├── discover_tab.dart    # 发现页
│   │   └── playlist_tab.dart    # 歌单页
│   ├── player/
│   │   └── player_page.dart     # 全屏播放页
│   ├── search/
│   │   └── search_page.dart     # 搜索页
│   └── settings/
│       └── settings_page.dart   # 设置页
├── widgets/                     # 通用组件
│   ├── song_list_tile.dart      # 歌曲列表项
│   ├── mini_player.dart         # 底部迷你播放器
│   ├── progress_bar.dart        # 播放进度条
│   ├── playlist_header.dart     # 歌单头部
│   ├── empty_state.dart         # 空状态提示
│   └── loading_shimmer.dart     # 加载骨架屏
└── utils/                       # 工具类
    ├── constants.dart           # 常量定义
    └── helpers.dart             # 辅助函数
```

## 快速开始

### 1. 创建 Flutter 项目

```bash
flutter create music_player_project
cd music_player_project
```

### 2. 复制源码

将本项目的 `lib/` 和 `pubspec.yaml` 复制到新项目中：

```bash
cp -r /path/to/music_player/lib/* music_player_project/lib/
cp /path/to/music_player/pubspec.yaml music_player_project/pubspec.yaml
```

### 3. 安装依赖

```bash
cd music_player_project
flutter pub get
```

### 4. 创建资源目录

```bash
mkdir -p assets/images assets/songs
```

### 5. 运行

```bash
# macOS
flutter run -d macos

# iOS
flutter run -d ios

# Android
flutter run -d android

# Web
flutter run -d chrome
```

## 核心功能

### 音频播放
- 播放/暂停/上一首/下一首
- 播放进度拖拽
- 播放模式：顺序、随机、单曲循环、列表循环
- 后台播放 + 锁屏控制

### 歌曲管理
- 本地歌曲扫描
- 封面图显示
- 歌曲信息（标题/艺术家/专辑）

### 歌单系统
- 创建/删除歌单
- 添加/移除歌曲
- 收藏功能

### 搜索
- 跨音源搜索（插件化架构）
- 搜索历史记录
- 实时搜索建议

### 个性化
- 深色/浅色主题切换
- 播放历史记录
- 喜欢的歌曲

## 插件化音源架构

本项目采用插件化架构设计，音源与播放器核心解耦：

```dart
// 实现自定义音源插件
class MyPlugin extends MusicSourcePlugin {
  @override
  String get name => '我的音源';
  
  @override
  Future<SearchResult> search(String keyword) async {
    // 实现搜索逻辑
  }
  
  @override
  Future<String> getPlayUrl(String songId) async {
    // 返回音频流地址
  }
}

// 注册插件
PluginManager().registerPlugin(MyPlugin());
```

### 内置音源

1. **网易云音乐** (netease_plugin.dart)
   - 非官方 API，仅供学习研究
   - 支持搜索、播放、歌词、歌单

2. **Jamendo** (jamendo_plugin.dart)
   - CC 协议免费音乐
   - 合法可商用
   - 支持搜索和播放

## 数据存储

使用 SQLite 存储本地数据：

- 歌曲信息
- 歌单和歌单歌曲
- 播放历史
- 搜索历史

使用 SharedPreferences 存储：

- 用户设置（主题、播放模式等）
- 喜欢的歌曲 ID

## 平台支持

- ✅ macOS
- ✅ iOS
- ✅ Android
- ✅ Web
- ✅ Windows (需要额外配置)
- ✅ Linux (需要额外配置)

## 注意事项

1. **版权说明**
   - 网易云音乐插件仅供学习研究，不得用于商业用途
   - Jamendo 音乐为 CC 协议，可合法使用
   - 请遵守当地法律法规

2. **音频权限**
   - Android 需要存储权限扫描本地文件
   - iOS 需要在 Info.plist 中配置音频权限

3. **网络请求**
   - 网易云音乐 API 可能随时变更
   - 建议实现多个音源插件以提高可用性

## 开发计划

### P0 (MVP)
- [x] 音频播放核心
- [x] 本地歌曲扫描
- [x] 基础 UI
- [x] 后台播放

### P1
- [x] 歌单管理
- [x] 搜索功能
- [x] 封面显示
- [ ] 歌词同步

### P2
- [ ] 均衡器
- [ ] 主题切换
- [ ] 播放动画

### P3
- [ ] 云同步
- [ ] 跨设备
- [ ] 插件系统完善

## License

MIT License - 仅供学习研究使用
