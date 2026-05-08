import 'dart:async';
import 'dart:math';

import 'package:audio_session/audio_session.dart';
import 'package:just_audio/just_audio.dart';

import '../models/song.dart';

/// 播放模式枚举
enum PlayMode {
  /// 顺序播放
  sequential,

  /// 随机播放
  shuffle,

  /// 单曲循环
  singleLoop,

  /// 列表循环
  listLoop,
}

/// 音频播放服务
///
/// 封装 just_audio 的 AudioPlayer，提供完整的音乐播放功能，
/// 包括播放列表管理、播放模式切换、音频焦点处理等。
class MusicAudioService {
  /// 音频播放器实例
  final AudioPlayer _player = AudioPlayer();

  /// 当前播放列表
  final List<Song> _playlist = [];

  /// 随机播放时的索引映射
  final List<int> _shuffleIndices = [];

  /// 当前播放索引
  int _currentIndex = -1;

  /// 当前播放模式
  PlayMode _playMode = PlayMode.sequential;

  /// 是否已初始化音频会话
  bool _isSessionInitialized = false;

  /// 当前播放列表是否为随机排序状态
  bool _isShuffleApplied = false;

  // ==================== 流 ====================

  /// 播放进度流（当前位置）
  Stream<Duration> get positionStream => _player.positionStream;

  /// 播放时长流（总时长）
  Stream<Duration?> get durationStream => _player.durationStream;

  /// 播放器状态流
  Stream<PlayerState> get playerStateStream => _player.playerStateStream;

  /// 播放完成事件流
  Stream<void> get completedStream => _player.processingStateStream
      .where((state) => state == ProcessingState.completed);

  // ==================== 属性 ====================

  /// 当前正在播放的歌曲
  Song? get currentSong =>
      _currentIndex >= 0 && _currentIndex < _playlist.length
          ? _playlist[_currentIndex]
          : null;

  /// 当前播放列表（只读副本）
  List<Song> get playlist => List.unmodifiable(_playlist);

  /// 是否正在播放
  bool get isPlaying => _player.playing;

  /// 当前播放模式
  PlayMode get playMode => _playMode;

  /// 当前播放位置
  Duration get position => _player.position;

  /// 总时长
  Duration? get duration => _player.duration;

  /// 当前播放索引
  int get currentIndex => _currentIndex;

  /// 播放列表长度
  int get playlistLength => _playlist.length;

  // ==================== 构造 ====================

  /// 单例模式
  static final MusicAudioService _instance = MusicAudioService._internal();

  factory MusicAudioService() => _instance;

  MusicAudioService._internal() {
    _initAudioSession();
    _setupPlayerListeners();
  }

  /// 初始化音频会话
  ///
  /// 配置音频焦点处理，确保与其他音频应用的正确交互。
  /// Android 端处理通知栏控制、锁屏控制等。
  Future<void> _initAudioSession() async {
    if (_isSessionInitialized) return;

    try {
      final session = await AudioSession.instance;
      await session.configure(const AudioSessionConfiguration.speech());

      // 监听音频焦点变化
      session.interruptionEventStream.listen((event) {
        if (event.begin) {
          switch (event.type) {
            case AudioInterruptionType.duck:
              // 其他应用降低音量
              _player.setVolume((_player.volume * 0.4).clamp(0.0, 1.0));
              break;
            case AudioInterruptionType.pause:
              _player.pause();
              break;
            case AudioInterruptionType.unknown:
              _player.pause();
              break;
          }
        } else {
          switch (event.type) {
            case AudioInterruptionType.duck:
              // 恢复音量
              _player.setVolume(1.0);
              break;
            case AudioInterruptionType.pause:
              _player.play();
              break;
            case AudioInterruptionType.unknown:
              break;
          }
        }
      });

      // 监听耳机/蓝牙断开事件
      session.becomingNoisyEventStream.listen((event) {
        if (_player.playing) {
          _player.pause();
        }
      });

      _isSessionInitialized = true;
    } catch (e) {
      print('初始化音频会话失败: $e');
    }
  }

  /// 设置播放器监听器
  void _setupPlayerListeners() {
    // 监听播放完成，自动播放下一首
    _player.processingStateStream.listen((state) {
      if (state == ProcessingState.completed) {
        _onPlaybackCompleted();
      }
    });
  }

  /// 播放完成回调
  void _onPlaybackCompleted() {
    switch (_playMode) {
      case PlayMode.singleLoop:
        // 单曲循环：重新播放当前歌曲
        _player.seek(Duration.zero);
        _player.play();
        break;
      case PlayMode.listLoop:
      case PlayMode.sequential:
      case PlayMode.shuffle:
        // 自动播放下一首
        next();
        break;
    }
  }

  // ==================== 播放控制 ====================

  /// 播放指定歌曲
  ///
  /// 设置音频源并开始播放。如果歌曲已在当前播放列表中，
  /// 则跳转到该歌曲；否则设置为单曲播放。
  Future<void> play(Song song) async {
    try {
      final url = song.playUrl;
      if (url == null || url.isEmpty) {
        print('歌曲播放地址为空: ${song.name}');
        return;
      }

      // 检查歌曲是否在当前播放列表中
      final index = _playlist.indexWhere((s) => s.uniqueKey == song.uniqueKey);
      if (index >= 0) {
        _currentIndex = index;
      } else {
        // 添加到播放列表末尾并设置为当前
        _playlist.add(song);
        _currentIndex = _playlist.length - 1;
      }

      await _player.setUrl(url);
      await _player.play();
    } catch (e) {
      print('播放歌曲失败: ${song.name}, 错误: $e');
      rethrow;
    }
  }

  /// 播放歌曲列表
  ///
  /// [songs] 歌曲列表
  /// [startIndex] 起始播放索引，默认为0
  Future<void> playList(List<Song> songs, {int startIndex = 0}) async {
    if (songs.isEmpty) return;

    try {
      _playlist
        ..clear()
        ..addAll(songs);

      // 生成随机索引（如果处于随机播放模式）
      _generateShuffleIndices();

      // 校验起始索引
      _currentIndex = startIndex.clamp(0, songs.length - 1);

      await _playCurrent();
    } catch (e) {
      print('播放列表失败: $e');
      rethrow;
    }
  }

  /// 播放当前索引对应的歌曲
  Future<void> _playCurrent() async {
    if (_playlist.isEmpty || _currentIndex < 0 || _currentIndex >= _playlist.length) {
      return;
    }

    final song = _playlist[_currentIndex];
    final url = song.playUrl;

    if (url == null || url.isEmpty) {
      print('歌曲播放地址为空: ${song.name}');
      // 尝试自动跳到下一首
      if (_playlist.length > 1) {
        next();
      }
      return;
    }

    await _player.setUrl(url);
    await _player.play();
  }

  /// 暂停播放
  Future<void> pause() async {
    try {
      await _player.pause();
    } catch (e) {
      print('暂停播放失败: $e');
    }
  }

  /// 恢复播放
  Future<void> resume() async {
    try {
      await _player.play();
    } catch (e) {
      print('恢复播放失败: $e');
    }
  }

  /// 停止播放
  Future<void> stop() async {
    try {
      await _player.stop();
    } catch (e) {
      print('停止播放失败: $e');
    }
  }

  /// 跳转到指定位置
  ///
  /// [position] 目标播放位置
  Future<void> seek(Duration position) async {
    try {
      await _player.seek(position);
    } catch (e) {
      print('跳转位置失败: $e');
    }
  }

  /// 播放下一首
  Future<void> next() async {
    if (_playlist.isEmpty) return;

    try {
      switch (_playMode) {
        case PlayMode.shuffle:
          _currentIndex = _getNextShuffleIndex();
          break;
        case PlayMode.singleLoop:
          // 单曲循环模式下 next 也跳到下一首
          _currentIndex = (_currentIndex + 1) % _playlist.length;
          break;
        case PlayMode.sequential:
          if (_currentIndex < _playlist.length - 1) {
            _currentIndex++;
          } else {
            // 顺序播放到末尾停止
            await stop();
            return;
          }
          break;
        case PlayMode.listLoop:
          _currentIndex = (_currentIndex + 1) % _playlist.length;
          break;
      }

      await _playCurrent();
    } catch (e) {
      print('播放下一首失败: $e');
    }
  }

  /// 播放上一首
  Future<void> previous() async {
    if (_playlist.isEmpty) return;

    try {
      // 如果已播放超过3秒，则重头开始播放当前歌曲
      if (_player.position.inSeconds > 3) {
        await _player.seek(Duration.zero);
        return;
      }

      switch (_playMode) {
        case PlayMode.shuffle:
          _currentIndex = _getPreviousShuffleIndex();
          break;
        case PlayMode.singleLoop:
          _currentIndex =
              (_currentIndex - 1 + _playlist.length) % _playlist.length;
          break;
        case PlayMode.sequential:
          if (_currentIndex > 0) {
            _currentIndex--;
          } else {
            // 已经是第一首，重头播放
            await _player.seek(Duration.zero);
            return;
          }
          break;
        case PlayMode.listLoop:
          _currentIndex =
              (_currentIndex - 1 + _playlist.length) % _playlist.length;
          break;
      }

      await _playCurrent();
    } catch (e) {
      print('播放上一首失败: $e');
    }
  }

  // ==================== 播放模式 ====================

  /// 设置播放模式
  ///
  /// [mode] 播放模式
  void setPlayMode(PlayMode mode) {
    _playMode = mode;

    if (mode == PlayMode.shuffle) {
      _generateShuffleIndices();
    }

    print('播放模式已切换: ${mode.name}');
  }

  /// 循环切换播放模式
  ///
  /// 顺序 → 随机 → 单曲循环 → 列表循环 → 顺序
  PlayMode togglePlayMode() {
    final modes = PlayMode.values;
    final nextIndex = (modes.indexOf(_playMode) + 1) % modes.length;
    setPlayMode(modes[nextIndex]);
    return _playMode;
  }

  // ==================== 随机播放 ====================

  /// 生成随机播放索引
  void _generateShuffleIndices() {
    _shuffleIndices.clear();
    for (int i = 0; i < _playlist.length; i++) {
      _shuffleIndices.add(i);
    }
    _shuffleIndices.shuffle(Random());
    _isShuffleApplied = true;
  }

  /// 获取随机播放下一个索引
  int _getNextShuffleIndex() {
    if (_playlist.isEmpty) return 0;

    if (!_isShuffleApplied) {
      _generateShuffleIndices();
    }

    final currentShufflePos = _shuffleIndices.indexOf(_currentIndex);
    final nextShufflePos = (currentShufflePos + 1) % _shuffleIndices.length;
    return _shuffleIndices[nextShufflePos];
  }

  /// 获取随机播放上一个索引
  int _getPreviousShuffleIndex() {
    if (_playlist.isEmpty) return 0;

    if (!_isShuffleApplied) {
      _generateShuffleIndices();
    }

    final currentShufflePos = _shuffleIndices.indexOf(_currentIndex);
    final prevShufflePos =
        (currentShufflePos - 1 + _shuffleIndices.length) %
            _shuffleIndices.length;
    return _shuffleIndices[prevShufflePos];
  }

  // ==================== 播放列表操作 ====================

  /// 添加歌曲到播放列表末尾
  void addToPlaylist(Song song) {
    _playlist.add(song);
  }

  /// 从播放列表中移除歌曲
  void removeFromPlaylist(Song song) {
    final index = _playlist.indexWhere((s) => s.uniqueKey == song.uniqueKey);
    if (index < 0) return;

    _playlist.removeAt(index);

    if (_playlist.isEmpty) {
      _currentIndex = -1;
    } else if (index < _currentIndex) {
      _currentIndex--;
    } else if (index == _currentIndex) {
      // 当前正在播放的歌曲被移除
      if (_currentIndex >= _playlist.length) {
        _currentIndex = _playlist.length - 1;
      }
      _playCurrent();
    }
  }

  /// 清空播放列表
  void clearPlaylist() {
    _playlist.clear();
    _shuffleIndices.clear();
    _currentIndex = -1;
    _isShuffleApplied = false;
  }

  /// 跳转到播放列表中的指定索引
  Future<void> seekToIndex(int index) async {
    if (index < 0 || index >= _playlist.length) return;

    _currentIndex = index;
    await _playCurrent();
  }

  // ==================== 音量控制 ====================

  /// 设置音量 (0.0 - 1.0)
  Future<void> setVolume(double volume) async {
    await _player.setVolume(volume.clamp(0.0, 1.0));
  }

  /// 设置播放速度
  Future<void> setSpeed(double speed) async {
    await _player.setSpeed(speed.clamp(0.5, 2.0));
  }

  // ==================== 资源释放 ====================

  /// 释放资源
  ///
  /// 销毁播放器，释放音频会话。在应用关闭时调用。
  Future<void> dispose() async {
    try {
      await _player.stop();
      await _player.dispose();
      _playlist.clear();
      _shuffleIndices.clear();
      _currentIndex = -1;
    } catch (e) {
      print('释放音频资源失败: $e');
    }
  }
}
