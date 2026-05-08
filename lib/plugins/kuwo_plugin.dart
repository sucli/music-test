/// 酷我音乐插件
///
/// 基于酷我音乐API实现的音乐来源插件。
/// 提供搜索、播放URL、歌词、排行榜、推荐歌单等功能。
///
/// 注意：此插件仅供学习研究使用。
library;

import 'package:dio/dio.dart';

import '../models/search_result.dart';
import '../models/song.dart';
import '../models/playlist.dart';
import '../models/lyric_line.dart';
import '../models/source_config.dart';
import 'music_source_plugin.dart';

class KuwoMusicPlugin implements MusicSourcePlugin {
  /// API基础地址
  static const String _baseUrl = 'https://www.kuwo.cn/api/www';

  /// HTTP请求客户端
  late Dio _dio;

  /// 插件是否已初始化
  bool _isInitialized = false;

  /// 配置信息
  SourceConfig? _config;

  @override
  String get name => '酷我音乐';

  @override
  String get id => 'kuwo';

  @override
  bool get isInitialized => _isInitialized;

  @override
  Future<void> initialize(SourceConfig config) async {
    try {
      _config = config;
      _dio = Dio(BaseOptions(
        baseUrl: _baseUrl,
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 15),
        headers: {
          'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) '
              'AppleWebKit/537.36 (KHTML, like Gecko) '
              'Chrome/120.0.0.0 Safari/537.36',
          'Referer': 'https://www.kuwo.cn/',
          'Accept': '*/*',
          if (config.cookie != null) 'Cookie': config.cookie!,
        },
      ));

      _dio.interceptors.add(InterceptorsWrapper(
        onError: (error, handler) {
          print('[KuwoPlugin] 请求错误: ${error.message}');
          handler.next(error);
        },
      ));

      _isInitialized = true;
      print('[KuwoPlugin] 酷我音乐插件初始化成功');
    } catch (e) {
      _isInitialized = false;
      print('[KuwoPlugin] 初始化失败: $e');
      rethrow;
    }
  }

  @override
  Future<SearchResult> search(String keyword, {int page = 1, int pageSize = 30}) async {
    _ensureInitialized();

    try {
      final response = await _dio.get('/search/searchMusicBykeyWord', queryParameters: {
        'key': keyword,
        'pn': page,
        'rn': pageSize,
        'httpsStatus': 1,
      });

      final data = response.data;
      if (data == null || data['data'] == null) {
        return SearchResult.empty(sourceId: id);
      }

      final songsJson = data['data']['list'] as List<dynamic>? ?? [];
      final totalCount = data['data']['total'] ?? 0;

      final songs = songsJson.map((json) {
        return Song(
          id: json['rid']?.toString() ?? '',
          name: json['name'] ?? '',
          artist: json['artist'] ?? '',
          album: json['album'] ?? '',
          coverUrl: json['pic'] ?? json['pic120'],
          duration: json['duration'] ?? 0,
          sourceId: id,
        );
      }).toList();

      return SearchResult(
        songs: songs,
        page: page,
        pageSize: pageSize,
        totalCount: totalCount,
        sourceId: id,
      );
    } on DioException catch (e) {
      print('[KuwoPlugin] 搜索失败: ${e.message}');
      return SearchResult.empty(sourceId: id);
    } catch (e) {
      print('[KuwoPlugin] 搜索解析失败: $e');
      return SearchResult.empty(sourceId: id);
    }
  }

  @override
  Future<String> getPlayUrl(String songId) async {
    _ensureInitialized();

    try {
      final response = await _dio.get('/music/musicInfo', queryParameters: {
        'mid': songId,
        'httpsStatus': 1,
      });

      final data = response.data;
      if (data == null || data['data'] == null) {
        throw Exception('获取播放URL失败：无数据');
      }

      final url = data['data']['url'] as String?;
      if (url == null || url.isEmpty) {
        throw Exception('获取播放URL失败：URL为空');
      }

      return url;
    } on DioException catch (e) {
      throw Exception('网络请求失败: ${e.message}');
    } catch (e) {
      if (e is Exception) rethrow;
      throw Exception('获取播放URL失败: $e');
    }
  }

  @override
  Future<List<LyricLine>> getLyrics(String songId) async {
    _ensureInitialized();

    try {
      final response = await _dio.get('/music/musicInfo', queryParameters: {
        'mid': songId,
        'httpsStatus': 1,
      });

      final data = response.data;
      if (data == null || data['data'] == null) {
        return [];
      }

      final lrcContent = data['data']?['lyric'] as String? ?? '';
      if (lrcContent.isEmpty) {
        return [];
      }
      return LyricLine.parseLrc(lrcContent);
    } on DioException catch (e) {
      print('[KuwoPlugin] 获取歌词失败: ${e.message}');
      return [];
    } catch (e) {
      print('[KuwoPlugin] 歌词解析失败: $e');
      return [];
    }
  }

  @override
  Future<List<Song>> getTopList(String listId) async {
    _ensureInitialized();

    try {
      final response = await _dio.get('/music/musicInfo', queryParameters: {
        'mid': listId,
        'httpsStatus': 1,
      });

      final data = response.data;
      if (data == null || data['data'] == null) {
        return [];
      }

      final tracks = data['data'] as List<dynamic>? ?? [];
      return tracks.map((json) {
        return Song(
          id: json['rid']?.toString() ?? '',
          name: json['name'] ?? '',
          artist: json['artist'] ?? '',
          album: json['album'] ?? '',
          coverUrl: json['pic'],
          duration: json['duration'] ?? 0,
          sourceId: id,
        );
      }).toList();
    } on DioException catch (e) {
      print('[KuwoPlugin] 获取排行榜失败: ${e.message}');
      return [];
    } catch (e) {
      print('[KuwoPlugin] 排行榜解析失败: $e');
      return [];
    }
  }

  @override
  Future<List<Playlist>> getRecommendPlaylists() async {
    _ensureInitialized();

    try {
      final response = await _dio.get('/music/musicInfo', queryParameters: {
        'type': 'recommend',
        'limit': 30,
        'httpsStatus': 1,
      });

      final data = response.data;
      if (data == null || data['data'] == null) {
        return [];
      }

      final results = data['data'] as List<dynamic>? ?? [];
      return results.map((json) {
        return Playlist(
          id: json['id']?.toString() ?? '',
          name: json['name'] ?? '',
          description: json['description'] ?? '',
          coverUrl: json['pic'],
          songCount: json['songCount'] ?? 0,
          playCount: json['playCount'] ?? 0,
          creator: json['creator'] ?? '',
          sourceId: id,
        );
      }).toList();
    } on DioException catch (e) {
      print('[KuwoPlugin] 获取推荐歌单失败: ${e.message}');
      return [];
    } catch (e) {
      print('[KuwoPlugin] 推荐歌单解析失败: $e');
      return [];
    }
  }

  void _ensureInitialized() {
    if (!_isInitialized) {
      throw StateError('插件 "$name" 尚未初始化，请先调用 initialize()');
    }
  }
}
