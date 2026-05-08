/// 播放器状态管理
///
/// 封装 MusicAudioService，管理播放器的所有状态，
/// 包括当前歌曲、播放列表、播放模式、播放历史等。
/// 通过 ChangeNotifier 通知 UI 更新。
library;

import 'dart:async';
import 'package:flutter/foundation.dart';

import '../models/song.dart';
import '../services/audio_service.dart';
import '../services/storage_service.dart';
import '../utils/constants.dart';
import '../utils/helpers.dart';

/// 播放器提供者
///
/// 负责管理全局播放状态，协调音频服务与持久化存储。
class PlayerProvider extends ChangeNotifier {
  final MusicAudioService _audioService = MusicAudioService();
  final StorageService _storageService = StorageService();

  // ====== 状态字段 ======

  /// 当前播放歌曲
  Song? _currentSong;

  /// 当前播放列表
  List<Song> _playlist = [];

  /// 是否正在播放
  bool _isPlaying = false;

  /// 当前播放位置
  Duration _position = Duration.zero;

  /// 总时长
  Duration _duration = Duration.zero;

  /// 播放模式
  PlayMode _playMode = PlayMode.listLoop;

  /// 播放历史
  List<Song> _playHistory = [];

  /// 喜欢的歌曲ID集合
  Set<String> _likedSongIds = {};

  // ====== 流订阅 ======
  StreamSubscription<Duration>? _positionSub;
  StreamSubscription<Duration>? _durationSub;
  StreamSubscription<bool>? _stateSub;
  StreamSubscription<Song?>? _currentSongSub;

  // ====== 位置更新定时器 ======
  Timer? _positionTimer;

  // ====== 公开状态 ======

  Song? get currentSong => _currentSong;
  List<Song> get playlist => List.unmodifiable(_playlist);
  bool get isPlaying => _isPlaying;
  Duration get position => _position;
  Duration get duration => _duration;
  PlayMode get playMode => _playMode;
  List<Song> get playHistory => List.unmodifiable(_playHistory);
  Set<String> get likedSongIds => Set.unmodifiable(_likedSongIds);

  /// 播放进度百分比 (0.0 ~ 1.0)
  double get progress {
    if (_duration.inMilliseconds == 0) return 0.0;
    return (_position.inMilliseconds / _duration.inMilliseconds).clamp(0.0, 1.0);
  }

  /// 初始化播放器
  ///
  /// 加载历史数据并监听音频服务的状态流。
  void init() {
    // 加载持久化数据
    _loadHistory();
    _loadLikedSongs();

    // 加载上次播放的播放模式
    _loadPlayMode();

    // 监听音频服务的流
    _positionSub = _audioService.positionStream.listen((pos) {
      _position = pos;
      notifyListeners();
    });

    _durationSub = _audioService.durationStream.listen((dur) {
      _duration = dur;
      notifyListeners();
    });

    _stateSub = _audioService.playerStateStream.listen((playing) {
      _isPlaying = playing;
      _updatePositionTimer();
      notifyListeners();
    });

    _currentSongSub = _audioService.currentSongStream.listen((song) {
      _currentSong = song;
      notifyListeners();
    });

    // 启动位置更新定时器
    _updatePositionTimer();
  }

  /// 更新位置更新定时器
  void _updatePositionTimer() {
    _positionTimer?.cancel();
    if (_isPlaying) {
      _positionTimer = Timer.periodic(
        const Duration(milliseconds: AppDurations.positionUpdateInterval),
        (_) {
          if (_audioService.isPlaying) {
            _position += const Duration(milliseconds: AppDurations.positionUpdateInterval);
            _positionController.add(_position);
          }
        },
      );
    }
  }

  /// 临时流控制器用于内部位置更新
  final _positionController = StreamController<Duration>.broadcast();

  // ====== 播放控制方法 ======

  /// 播放指定歌曲
  ///
  /// 会将歌曲添加到播放历史并开始播放。
  Future<void> playSong(Song song) async {
    try {
      _currentSong = song;
      await _audioService.play(song);
      addToHistory(song);
      _isPlaying = true;
      notifyListeners();
    } catch (e) {
      debugPrint('[PlayerProvider] 播放歌曲失败: $e');
    }
  }

  /// 从播放列表的指定索引开始播放
  ///
  /// [songs] 歌曲列表
  /// [index] 起始播放索引
  Future<void> playFromPlaylist(List<Song> songs, int index) async {
    try {
      _playlist = List.from(songs);
      await _audioService.playFromList(songs, index);
      _currentSong = songs[index];
      _isPlaying = true;
      addToHistory(songs[index]);
      notifyListeners();
    } catch (e) {
      debugPrint('[PlayerProvider] 从列表播放失败: $e');
    }
  }

  /// 切换播放/暂停状态
  Future<void> togglePlay() async {
    try {
      await _audioService.togglePlay();
      _isPlaying = _audioService.isPlaying;
      notifyListeners();
    } catch (e) {
      debugPrint('[PlayerProvider] 切换播放状态失败: $e');
    }
  }

  /// 播放下一首
  Future<void> next() async {
    try {
      await _audioService.next();
      final song = _audioService.currentSong;
      if (song != null) {
        _currentSong = song;
        addToHistory(song);
      }
      notifyListeners();
    } catch (e) {
      debugPrint('[PlayerProvider] 播放下一首失败: $e');
    }
  }

  /// 播放上一首
  Future<void> previous() async {
    try {
      await _audioService.previous();
      final song = _audioService.currentSong;
      if (song != null) {
        _currentSong = song;
        addToHistory(song);
      }
      notifyListeners();
    } catch (e) {
      debugPrint('[PlayerProvider] 播放上一首失败: $e');
    }
  }

  /// 跳转到指定播放位置
  Future<void> seek(Duration position) async {
    try {
      await _audioService.seek(position);
      _position = position;
      notifyListeners();
    } catch (e) {
      debugPrint('[PlayerProvider] 跳转播放位置失败: $e');
    }
  }

  /// 切换播放模式
  ///
  /// 按照 列表循环 -> 单曲循环 -> 随机播放 -> 顺序播放 的顺序切换。
  void togglePlayMode() {
    _playMode = _audioService.togglePlayMode();
    _savePlayMode();
    notifyListeners();
  }

  /// 获取播放模式的中文描述
  String get playModeLabel {
    switch (_playMode) {
      case PlayMode.listLoop:
        return AppStrings.playModeListLoop;
      case PlayMode.singleLoop:
        return AppStrings.playModeSingleLoop;
      case PlayMode.random:
        return AppStrings.playModeRandom;
      case PlayMode.sequential:
        return AppStrings.playModeSequential;
    }
  }

  /// 获取播放模式的图标名称
  String get playModeIcon {
    switch (_playMode) {
      case PlayMode.listLoop:
        return 'repeat';
      case PlayMode.singleLoop:
        return 'repeat_one';
      case PlayMode.random:
        return 'shuffle';
      case PlayMode.sequential:
        return 'arrow_forward';
    }
  }

  // ====== 喜欢功能 ======

  /// 切换歌曲的喜欢状态
  void toggleLike(String songId) {
    if (_likedSongIds.contains(songId)) {
      _likedSongIds.remove(songId);
    } else {
      _likedSongIds.add(songId);
    }
    _saveLikedSongs();
    notifyListeners();
  }

  /// 检查歌曲是否已喜欢
  bool isLiked(String songId) => _likedSongIds.contains(songId);

  // ====== 播放历史 ======

  /// 添加歌曲到播放历史
  ///
  /// 会自动去重并限制历史记录数量。
  void addToHistory(Song song) {
    // 移除已存在的相同歌曲
    _playHistory.removeWhere((s) => s.id == song.id && s.sourceId == song.sourceId);
    // 添加到历史最前面
    _playHistory.insert(0, song);
    // 限制历史记录数量
    if (_playHistory.length > AppConstants.maxHistoryCount) {
      _playHistory = _playHistory.sublist(0, AppConstants.maxHistoryCount);
    }
    _saveHistory();
    notifyListeners();
  }

  /// 清空播放历史
  void clearHistory() {
    _playHistory.clear();
    _saveHistory();
    notifyListeners();
  }

  // ====== 内部持久化方法 ======

  void _loadHistory() {
    try {
      _playHistory = _storageService.getPlayHistory();
    } catch (e) {
      debugPrint('[PlayerProvider] 加载播放历史失败: $e');
      _playHistory = [];
    }
  }

  void _saveHistory() {
    try {
      _storageService.savePlayHistory(_playHistory);
    } catch (e) {
      debugPrint('[PlayerProvider] 保存播放历史失败: $e');
    }
  }

  void _loadLikedSongs() {
    try {
      final ids = _storageService.getLikedSongIds();
      _likedSongIds = Set.from(ids);
    } catch (e) {
      debugPrint('[PlayerProvider] 加载喜欢列表失败: $e');
      _likedSongIds = {};
    }
  }

  void _saveLikedSongs() {
    try {
      _storageService.saveLikedSongIds(_likedSongIds.toList());
    } catch (e) {
      debugPrint('[PlayerProvider] 保存喜欢列表失败: $e');
    }
  }

  void _loadPlayMode() {
    // 播放模式使用简单的持久化方案，这里从存储读取
    // 实际项目中可以使用 SharedPreferences 存储
  }

  void _savePlayMode() {
    // 播放模式持久化，实际项目中可使用 SharedPreferences
  }

  // ====== 释放资源 ======

  @override
  void dispose() {
    _positionSub?.cancel();
    _durationSub?.cancel();
    _stateSub?.cancel();
    _currentSongSub?.cancel();
    _positionTimer?.cancel();
    _positionController.close();
    super.dispose();
  }
}
