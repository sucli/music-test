/// 歌单状态管理
///
/// 负责管理用户创建的本地歌单，包括增删改查操作，
/// 通过 StorageService 持久化歌单数据。
library;

import 'package:flutter/foundation.dart';

import '../models/song.dart';
import '../models/playlist.dart';
import '../services/storage_service.dart';

/// 歌单提供者
///
/// 负责管理本地歌单的完整生命周期，包括创建、删除、
/// 添加歌曲、移除歌曲等操作。
class PlaylistProvider extends ChangeNotifier {
  final StorageService _storageService = StorageService();

  // ====== 状态字段 ======

  /// 所有歌单列表
  List<Playlist> _playlists = [];

  /// 当前选中的歌单详情
  Playlist? _currentPlaylist;

  /// 是否正在加载
  bool _isLoading = false;

  // ====== 公开状态 ======

  List<Playlist> get playlists => List.unmodifiable(_playlists);
  Playlist? get currentPlaylist => _currentPlaylist;
  bool get isLoading => _isLoading;

  /// 歌单总数
  int get playlistCount => _playlists.length;

  /// 初始化，加载歌单列表
  void init() {
    loadPlaylists();
  }

  /// 加载所有歌单
  Future<void> loadPlaylists() async {
    _isLoading = true;
    notifyListeners();

    try {
      _playlists = _storageService.getPlaylists();
    } catch (e) {
      debugPrint('[PlaylistProvider] 加载歌单列表失败: $e');
      _playlists = [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// 创建新歌单
  ///
  /// [name] 歌单名称
  /// [description] 歌单描述（可选）
  ///
  /// 返回新创建的歌单ID
  Future<String> createPlaylist(String name, String? description) async {
    if (name.trim().isEmpty) {
      throw ArgumentError('歌单名称不能为空');
    }

    final id = 'local_${DateTime.now().millisecondsSinceEpoch}';
    final newPlaylist = Playlist(
      id: id,
      name: name.trim(),
      description: (description ?? '').trim(),
      sourceId: 'local',
    );

    try {
      await _storageService.createPlaylist(name, description);
      // 重新加载歌单列表以获取最新数据
      await loadPlaylists();
      return id;
    } catch (e) {
      debugPrint('[PlaylistProvider] 创建歌单失败: $e');
      rethrow;
    }
  }

  /// 删除歌单
  ///
  /// [id] 要删除的歌单ID
  Future<void> deletePlaylist(String id) async {
    try {
      await _storageService.deletePlaylist(id);
      _playlists.removeWhere((p) => p.id == id);

      // 如果删除的是当前选中的歌单，则清空
      if (_currentPlaylist?.id == id) {
        _currentPlaylist = null;
      }

      notifyListeners();
    } catch (e) {
      debugPrint('[PlaylistProvider] 删除歌单失败: $e');
      rethrow;
    }
  }

  /// 添加歌曲到歌单
  ///
  /// [playlistId] 目标歌单ID
  /// [song] 要添加的歌曲
  Future<void> addSongToPlaylist(String playlistId, Song song) async {
    try {
      await _storageService.addSongToPlaylist(playlistId, song);

      // 更新内存中的歌单数据
      final idx = _playlists.indexWhere((p) => p.id == playlistId);
      if (idx != -1) {
        final old = _playlists[idx];
        _playlists[idx] = Playlist(
          id: old.id,
          name: old.name,
          description: old.description,
          coverUrl: old.coverUrl,
          songs: [...old.songs, song],
          songCount: old.songs.length + 1,
          sourceId: old.sourceId,
        );
      }

      // 更新当前歌单详情
      if (_currentPlaylist?.id == playlistId) {
        await loadPlaylistDetail(playlistId);
      }

      notifyListeners();
    } catch (e) {
      debugPrint('[PlaylistProvider] 添加歌曲到歌单失败: $e');
      rethrow;
    }
  }

  /// 从歌单移除歌曲
  ///
  /// [playlistId] 目标歌单ID
  /// [songId] 要移除的歌曲ID
  Future<void> removeSongFromPlaylist(String playlistId, String songId) async {
    try {
      await _storageService.removeSongFromPlaylist(playlistId, songId);

      // 更新内存中的歌单数据
      final idx = _playlists.indexWhere((p) => p.id == playlistId);
      if (idx != -1) {
        final old = _playlists[idx];
        final updatedSongs = old.songs.where((s) => s.id != songId).toList();
        _playlists[idx] = Playlist(
          id: old.id,
          name: old.name,
          description: old.description,
          coverUrl: old.coverUrl,
          songs: updatedSongs,
          songCount: updatedSongs.length,
          sourceId: old.sourceId,
        );
      }

      // 更新当前歌单详情
      if (_currentPlaylist?.id == playlistId) {
        await loadPlaylistDetail(playlistId);
      }

      notifyListeners();
    } catch (e) {
      debugPrint('[PlaylistProvider] 从歌单移除歌曲失败: $e');
      rethrow;
    }
  }

  /// 加载歌单详情
  ///
  /// [playlistId] 歌单ID
  Future<void> loadPlaylistDetail(String playlistId) async {
    _isLoading = true;
    notifyListeners();

    try {
      final playlist = _storageService.getPlaylistDetail(playlistId);
      _currentPlaylist = playlist;
    } catch (e) {
      debugPrint('[PlaylistProvider] 加载歌单详情失败: $e');
      _currentPlaylist = null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// 清空当前歌单详情
  void clearCurrentPlaylist() {
    _currentPlaylist = null;
    notifyListeners();
  }

  /// 检查歌曲是否在指定歌单中
  bool isSongInPlaylist(String playlistId, String songId) {
    final playlist = _playlists.where((p) => p.id == playlistId).firstOrNull;
    return playlist?.songs.any((s) => s.id == songId) ?? false;
  }
}
