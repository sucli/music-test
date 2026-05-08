import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;

import '../models/song.dart';

/// 本地存储服务
///
/// 使用 sqflite 管理 SQLite 数据库，提供歌曲、歌单、
/// 播放历史、搜索历史的本地持久化存储。
/// 采用单例模式确保全局唯一实例。
class StorageService {
  /// 数据库实例
  Database? _database;

  /// 数据库名称
  static const String _dbName = 'music_player.db';

  /// 数据库版本
  static const int _dbVersion = 1;

  /// 单例实例
  static final StorageService _instance = StorageService._internal();

  /// 获取单例实例
  factory StorageService() => _instance;

  StorageService._internal();

  /// 获取数据库实例
  Database get database {
    if (_database == null) {
      throw StateError('数据库未初始化，请先调用 init() 方法');
    }
    return _database!;
  }

  // ==================== 初始化 ====================

  /// 初始化数据库
  ///
  /// 创建或打开 SQLite 数据库，执行版本迁移。
  /// 应在应用启动时调用。
  Future<void> init() async {
    try {
      final dbPath = await getDatabasesPath();
      final path = p.join(dbPath, _dbName);

      _database = await openDatabase(
        path,
        version: _dbVersion,
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
        onConfigure: _onConfigure,
      );

      print('数据库初始化成功');
    } catch (e) {
      print('数据库初始化失败: $e');
      rethrow;
    }
  }

  /// 数据库配置
  ///
  /// 启用外键约束支持
  Future<void> _onConfigure(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }

  /// 数据库首次创建
  ///
  /// 创建所有数据表
  Future<void> _onCreate(Database db, int version) async {
    // 歌曲表
    await db.execute('''
      CREATE TABLE songs (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        artist TEXT NOT NULL,
        album TEXT DEFAULT '',
        coverUrl TEXT,
        duration INTEGER DEFAULT 0,
        sourceId TEXT NOT NULL,
        audioUrl TEXT,
        lyric TEXT,
        isLiked INTEGER DEFAULT 0,
        playCount INTEGER DEFAULT 0,
        createdAt INTEGER NOT NULL
      )
    ''');

    // 歌单表
    await db.execute('''
      CREATE TABLE playlists (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        description TEXT DEFAULT '',
        coverUrl TEXT,
        createdAt INTEGER NOT NULL,
        updatedAt INTEGER NOT NULL
      )
    ''');

    // 歌单-歌曲关联表（多对多）
    await db.execute('''
      CREATE TABLE playlist_songs (
        playlistId TEXT NOT NULL,
        songId TEXT NOT NULL,
        position INTEGER NOT NULL,
        PRIMARY KEY (playlistId, songId),
        FOREIGN KEY (playlistId) REFERENCES playlists(id) ON DELETE CASCADE,
        FOREIGN KEY (songId) REFERENCES songs(id) ON DELETE CASCADE
      )
    ''');

    // 播放历史表
    await db.execute('''
      CREATE TABLE play_history (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        songId TEXT NOT NULL,
        playedAt INTEGER NOT NULL
      )
    ''');

    // 搜索历史表
    await db.execute('''
      CREATE TABLE search_history (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        keyword TEXT NOT NULL,
        searchedAt INTEGER NOT NULL
      )
    ''');

    // 创建索引以加速查询
    await db.execute(
        'CREATE INDEX idx_play_history_songId ON play_history(songId)');
    await db.execute(
        'CREATE INDEX idx_play_history_playedAt ON play_history(playedAt)');
    await db.execute(
        'CREATE INDEX idx_search_history_keyword ON search_history(keyword)');
    await db.execute(
        'CREATE INDEX idx_playlist_songs_playlistId ON playlist_songs(playlistId)');
    await db.execute(
        'CREATE INDEX idx_songs_isLiked ON songs(isLiked)');
  }

  /// 数据库升级
  ///
  /// 版本迁移逻辑，从旧版本升级到新版本。
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // 版本迁移示例：
    // if (oldVersion < 2) {
    //   await db.execute('ALTER TABLE songs ADD COLUMN newColumn TEXT');
    // }
    print('数据库升级: $oldVersion -> $newVersion');
  }

  // ==================== 歌曲 CRUD ====================

  /// 插入歌曲
  ///
  /// [song] 歌曲对象
  /// 返回插入的行ID
  Future<void> insertSong(Song song) async {
    try {
      await database.insert(
        'songs',
        {
          'id': song.id,
          'name': song.name,
          'artist': song.artist,
          'album': song.album,
          'coverUrl': song.coverUrl,
          'duration': song.duration,
          'sourceId': song.sourceId,
          'audioUrl': song.playUrl,
          'lyric': null,
          'isLiked': 0,
          'playCount': 0,
          'createdAt': DateTime.now().millisecondsSinceEpoch,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } catch (e) {
      print('插入歌曲失败: ${song.name}, 错误: $e');
      rethrow;
    }
  }

  /// 批量插入歌曲
  ///
  /// [songs] 歌曲列表
  Future<void> insertSongs(List<Song> songs) async {
    try {
      final batch = database.batch();
      final now = DateTime.now().millisecondsSinceEpoch;

      for (final song in songs) {
        batch.insert(
          'songs',
          {
            'id': song.id,
            'name': song.name,
            'artist': song.artist,
            'album': song.album,
            'coverUrl': song.coverUrl,
            'duration': song.duration,
            'sourceId': song.sourceId,
            'audioUrl': song.playUrl,
            'lyric': null,
            'isLiked': 0,
            'playCount': 0,
            'createdAt': now,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }

      await batch.commit(noResult: true);
    } catch (e) {
      print('批量插入歌曲失败: $e');
      rethrow;
    }
  }

  /// 获取单首歌曲
  ///
  /// [id] 歌曲ID
  /// [sourceId] 音源ID
  /// 返回歌曲对象，不存在则返回 null
  Future<Song?> getSong(String id, String sourceId) async {
    try {
      final result = await database.query(
        'songs',
        where: 'id = ? AND sourceId = ?',
        whereArgs: [id, sourceId],
        limit: 1,
      );

      if (result.isEmpty) return null;
      return _mapToSong(result.first);
    } catch (e) {
      print('获取歌曲失败: $id, 错误: $e');
      return null;
    }
  }

  /// 更新歌曲信息
  ///
  /// [song] 歌曲对象（通过 id 和 sourceId 匹配）
  /// 返回更新的行数
  Future<int> updateSong(Song song) async {
    try {
      return await database.update(
        'songs',
        {
          'name': song.name,
          'artist': song.artist,
          'album': song.album,
          'coverUrl': song.coverUrl,
          'duration': song.duration,
          'audioUrl': song.playUrl,
        },
        where: 'id = ? AND sourceId = ?',
        whereArgs: [song.id, song.sourceId],
      );
    } catch (e) {
      print('更新歌曲失败: ${song.name}, 错误: $e');
      rethrow;
    }
  }

  /// 删除歌曲
  ///
  /// [id] 歌曲ID
  /// [sourceId] 音源ID
  /// 返回删除的行数
  Future<int> deleteSong(String id, String sourceId) async {
    try {
      return await database.delete(
        'songs',
        where: 'id = ? AND sourceId = ?',
        whereArgs: [id, sourceId],
      );
    } catch (e) {
      print('删除歌曲失败: $id, 错误: $e');
      rethrow;
    }
  }

  /// 获取所有歌曲
  ///
  /// 返回歌曲列表，按创建时间降序排列
  Future<List<Song>> getAllSongs() async {
    try {
      final results = await database.query(
        'songs',
        orderBy: 'createdAt DESC',
      );

      return results.map((map) => _mapToSong(map)).toList();
    } catch (e) {
      print('获取所有歌曲失败: $e');
      return [];
    }
  }

  /// 获取已喜欢的歌曲
  ///
  /// 返回 isLiked 为 1 的歌曲列表
  Future<List<Song>> getLikedSongs() async {
    try {
      final results = await database.query(
        'songs',
        where: 'isLiked = 1',
        orderBy: 'createdAt DESC',
      );

      return results.map((map) => _mapToSong(map)).toList();
    } catch (e) {
      print('获取喜欢的歌曲失败: $e');
      return [];
    }
  }

  /// 切换歌曲喜欢状态
  ///
  /// [id] 歌曲ID
  /// [sourceId] 音源ID
  /// 返回更新后的新状态：true 表示已喜欢，false 表示取消喜欢
  Future<bool> toggleLike(String id, String sourceId) async {
    try {
      // 获取当前状态
      final result = await database.query(
        'songs',
        columns: ['isLiked'],
        where: 'id = ? AND sourceId = ?',
        whereArgs: [id, sourceId],
        limit: 1,
      );

      if (result.isEmpty) return false;

      final currentLiked = (result.first['isLiked'] as int) == 1;
      final newLiked = currentLiked ? 0 : 1;

      await database.update(
        'songs',
        {'isLiked': newLiked},
        where: 'id = ? AND sourceId = ?',
        whereArgs: [id, sourceId],
      );

      return newLiked == 1;
    } catch (e) {
      print('切换喜欢状态失败: $id, 错误: $e');
      return false;
    }
  }

  /// 增加播放次数
  ///
  /// [id] 歌曲ID
  /// [sourceId] 音源ID
  Future<void> incrementPlayCount(String id, String sourceId) async {
    try {
      await database.rawUpdate(
        'UPDATE songs SET playCount = playCount + 1 WHERE id = ? AND sourceId = ?',
        [id, sourceId],
      );
    } catch (e) {
      print('增加播放次数失败: $id, 错误: $e');
    }
  }

  /// 更新歌词
  ///
  /// [id] 歌曲ID
  /// [sourceId] 音源ID
  /// [lyric] 歌词内容
  Future<void> updateLyric(String id, String sourceId, String lyric) async {
    try {
      await database.update(
        'songs',
        {'lyric': lyric},
        where: 'id = ? AND sourceId = ?',
        whereArgs: [id, sourceId],
      );
    } catch (e) {
      print('更新歌词失败: $id, 错误: $e');
    }
  }

  /// 更新音频URL
  ///
  /// [id] 歌曲ID
  /// [sourceId] 音源ID
  /// [audioUrl] 音频URL
  Future<void> updateAudioUrl(
      String id, String sourceId, String audioUrl) async {
    try {
      await database.update(
        'songs',
        {'audioUrl': audioUrl},
        where: 'id = ? AND sourceId = ?',
        whereArgs: [id, sourceId],
      );
    } catch (e) {
      print('更新音频URL失败: $id, 错误: $e');
    }
  }

  // ==================== 歌单 CRUD ====================

  /// 插入歌单
  ///
  /// [name] 歌单名称
  /// [description] 歌单描述
  /// [coverUrl] 封面URL
  /// 返回生成的歌单ID
  Future<String> insertPlaylist(
    String name, {
    String description = '',
    String? coverUrl,
  }) async {
    try {
      final id = 'playlist_${DateTime.now().millisecondsSinceEpoch}';
      final now = DateTime.now().millisecondsSinceEpoch;

      await database.insert(
        'playlists',
        {
          'id': id,
          'name': name,
          'description': description,
          'coverUrl': coverUrl,
          'createdAt': now,
          'updatedAt': now,
        },
      );

      return id;
    } catch (e) {
      print('创建歌单失败: $name, 错误: $e');
      rethrow;
    }
  }

  /// 获取单个歌单
  ///
  /// [id] 歌单ID
  /// 返回包含歌曲列表的歌单信息 Map
  Future<Map<String, dynamic>?> getPlaylist(String id) async {
    try {
      final result = await database.query(
        'playlists',
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );

      if (result.isEmpty) return null;

      final playlistMap = Map<String, dynamic>.from(result.first);

      // 获取歌单中的歌曲
      final songs = await getPlaylistSongs(id);
      playlistMap['songs'] = songs;
      playlistMap['songCount'] = songs.length;

      return playlistMap;
    } catch (e) {
      print('获取歌单失败: $id, 错误: $e');
      return null;
    }
  }

  /// 更新歌单信息
  ///
  /// [id] 歌单ID
  /// [name] 歌单名称
  /// [description] 歌单描述
  /// [coverUrl] 封面URL
  Future<int> updatePlaylist(
    String id, {
    String? name,
    String? description,
    String? coverUrl,
  }) async {
    try {
      final updates = <String, dynamic>{
        'updatedAt': DateTime.now().millisecondsSinceEpoch,
      };

      if (name != null) updates['name'] = name;
      if (description != null) updates['description'] = description;
      if (coverUrl != null) updates['coverUrl'] = coverUrl;

      return await database.update(
        'playlists',
        updates,
        where: 'id = ?',
        whereArgs: [id],
      );
    } catch (e) {
      print('更新歌单失败: $id, 错误: $e');
      rethrow;
    }
  }

  /// 删除歌单
  ///
  /// [id] 歌单ID
  /// 同时删除关联表中的记录（通过外键级联删除）
  Future<int> deletePlaylist(String id) async {
    try {
      return await database.delete(
        'playlists',
        where: 'id = ?',
        whereArgs: [id],
      );
    } catch (e) {
      print('删除歌单失败: $id, 错误: $e');
      rethrow;
    }
  }

  /// 获取所有歌单
  ///
  /// 返回歌单列表，按更新时间降序排列
  Future<List<Map<String, dynamic>>> getAllPlaylists() async {
    try {
      final results = await database.query(
        'playlists',
        orderBy: 'updatedAt DESC',
      );

      return results.map((map) => Map<String, dynamic>.from(map)).toList();
    } catch (e) {
      print('获取所有歌单失败: $e');
      return [];
    }
  }

  // ==================== 歌单-歌曲关联 ====================

  /// 将歌曲添加到歌单
  ///
  /// [playlistId] 歌单ID
  /// [song] 歌曲对象
  /// [position] 歌曲在歌单中的位置，默认为末尾
  Future<void> addSongToPlaylist(
    String playlistId,
    Song song, {
    int? position,
  }) async {
    try {
      // 先确保歌曲存在于数据库
      final existingSong = await getSong(song.id, song.sourceId);
      if (existingSong == null) {
        await insertSong(song);
      }

      // 获取当前歌单歌曲数量，确定默认位置
      if (position == null) {
        final count = await database.rawQuery(
          'SELECT COUNT(*) as count FROM playlist_songs WHERE playlistId = ?',
          [playlistId],
        );
        position = (count.first['count'] as int);
      }

      await database.insert(
        'playlist_songs',
        {
          'playlistId': playlistId,
          'songId': song.id,
          'position': position,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

      // 更新歌单的更新时间
      await database.update(
        'playlists',
        {'updatedAt': DateTime.now().millisecondsSinceEpoch},
        where: 'id = ?',
        whereArgs: [playlistId],
      );
    } catch (e) {
      print('添加歌曲到歌单失败: $e');
      rethrow;
    }
  }

  /// 从歌单中移除歌曲
  ///
  /// [playlistId] 歌单ID
  /// [songId] 歌曲ID
  Future<void> removeSongFromPlaylist(String playlistId, String songId) async {
    try {
      await database.delete(
        'playlist_songs',
        where: 'playlistId = ? AND songId = ?',
        whereArgs: [playlistId, songId],
      );

      // 更新歌单的更新时间
      await database.update(
        'playlists',
        {'updatedAt': DateTime.now().millisecondsSinceEpoch},
        where: 'id = ?',
        whereArgs: [playlistId],
      );
    } catch (e) {
      print('从歌单移除歌曲失败: $e');
      rethrow;
    }
  }

  /// 获取歌单中的歌曲列表
  ///
  /// [playlistId] 歌单ID
  /// 按 position 排序返回歌曲列表
  Future<List<Song>> getPlaylistSongs(String playlistId) async {
    try {
      final results = await database.rawQuery('''
        SELECT s.* FROM songs s
        INNER JOIN playlist_songs ps ON s.id = ps.songId
        WHERE ps.playlistId = ?
        ORDER BY ps.position ASC
      ''', [playlistId]);

      return results.map((map) => _mapToSong(map)).toList();
    } catch (e) {
      print('获取歌单歌曲失败: $e');
      return [];
    }
  }

  /// 重新排序歌单中的歌曲
  ///
  /// [playlistId] 歌单ID
  /// [orderedSongIds] 按新顺序排列的歌曲ID列表
  Future<void> reorderPlaylistSongs(
      String playlistId, List<String> orderedSongIds) async {
    try {
      final batch = database.batch();

      for (int i = 0; i < orderedSongIds.length; i++) {
        batch.update(
          'playlist_songs',
          {'position': i},
          where: 'playlistId = ? AND songId = ?',
          whereArgs: [playlistId, orderedSongIds[i]],
        );
      }

      await batch.commit(noResult: true);

      // 更新歌单的更新时间
      await database.update(
        'playlists',
        {'updatedAt': DateTime.now().millisecondsSinceEpoch},
        where: 'id = ?',
        whereArgs: [playlistId],
      );
    } catch (e) {
      print('重排歌单歌曲失败: $e');
      rethrow;
    }
  }

  /// 检查歌曲是否在歌单中
  ///
  /// [playlistId] 歌单ID
  /// [songId] 歌曲ID
  /// 返回 true 表示歌曲在歌单中
  Future<bool> isSongInPlaylist(String playlistId, String songId) async {
    try {
      final result = await database.query(
        'playlist_songs',
        where: 'playlistId = ? AND songId = ?',
        whereArgs: [playlistId, songId],
        limit: 1,
      );

      return result.isNotEmpty;
    } catch (e) {
      print('检查歌单歌曲关系失败: $e');
      return false;
    }
  }

  // ==================== 播放历史 ====================

  /// 添加播放记录
  ///
  /// [songId] 歌曲ID
  /// 同时增加歌曲的播放次数
  Future<void> addToHistory(String songId) async {
    try {
      await database.insert(
        'play_history',
        {
          'songId': songId,
          'playedAt': DateTime.now().millisecondsSinceEpoch,
        },
      );
    } catch (e) {
      print('添加播放记录失败: $songId, 错误: $e');
    }
  }

  /// 获取播放历史
  ///
  /// [limit] 返回的最大记录数
  /// 返回播放历史列表（包含歌曲信息），按播放时间降序排列
  Future<List<Map<String, dynamic>>> getHistory(int limit) async {
    try {
      final results = await database.rawQuery('''
        SELECT ph.*, s.name as songName, s.artist, s.album, s.coverUrl,
               s.duration, s.sourceId, s.audioUrl
        FROM play_history ph
        LEFT JOIN songs s ON ph.songId = s.id
        ORDER BY ph.playedAt DESC
        LIMIT ?
      ''', [limit]);

      return results.map((map) => Map<String, dynamic>.from(map)).toList();
    } catch (e) {
      print('获取播放历史失败: $e');
      return [];
    }
  }

  /// 清空播放历史
  Future<void> clearHistory() async {
    try {
      await database.delete('play_history');
    } catch (e) {
      print('清空播放历史失败: $e');
      rethrow;
    }
  }

  // ==================== 搜索历史 ====================

  /// 添加搜索关键词
  ///
  /// 如果关键词已存在，先删除旧记录再插入（保持最新）
  Future<void> addSearchKeyword(String keyword) async {
    try {
      // 先删除相同的旧记录
      await database.delete(
        'search_history',
        where: 'keyword = ?',
        whereArgs: [keyword],
      );

      // 插入新记录
      await database.insert(
        'search_history',
        {
          'keyword': keyword,
          'searchedAt': DateTime.now().millisecondsSinceEpoch,
        },
      );
    } catch (e) {
      print('添加搜索关键词失败: $keyword, 错误: $e');
    }
  }

  /// 获取搜索历史关键词
  ///
  /// [limit] 返回的最大记录数
  /// 返回搜索关键词列表，按搜索时间降序排列
  Future<List<String>> getSearchKeywords(int limit) async {
    try {
      final results = await database.query(
        'search_history',
        columns: ['keyword'],
        orderBy: 'searchedAt DESC',
        limit: limit,
      );

      return results.map((map) => map['keyword'] as String).toList();
    } catch (e) {
      print('获取搜索历史失败: $e');
      return [];
    }
  }

  /// 清空搜索历史
  Future<void> clearSearchHistory() async {
    try {
      await database.delete('search_history');
    } catch (e) {
      print('清空搜索历史失败: $e');
      rethrow;
    }
  }

  /// 删除单条搜索记录
  ///
  /// [keyword] 关键词
  Future<void> deleteSearchKeyword(String keyword) async {
    try {
      await database.delete(
        'search_history',
        where: 'keyword = ?',
        whereArgs: [keyword],
      );
    } catch (e) {
      print('删除搜索关键词失败: $keyword, 错误: $e');
    }
  }

  // ==================== 辅助方法 ====================

  /// 将数据库行映射为 Song 对象
  Song _mapToSong(Map<String, dynamic> map) {
    final song = Song(
      id: map['id'] as String,
      name: map['name'] as String,
      artist: map['artist'] as String,
      album: (map['album'] as String?) ?? '',
      coverUrl: map['coverUrl'] as String?,
      duration: (map['duration'] as int?) ?? 0,
      sourceId: map['sourceId'] as String,
    );

    // 设置额外的播放URL
    final audioUrl = map['audioUrl'] as String?;
    if (audioUrl != null) {
      song.playUrl = audioUrl;
    }

    return song;
  }

  /// 关闭数据库连接
  ///
  /// 应在应用关闭时调用
  Future<void> close() async {
    try {
      await _database?.close();
      _database = null;
      print('数据库连接已关闭');
    } catch (e) {
      print('关闭数据库失败: $e');
    }
  }
}
