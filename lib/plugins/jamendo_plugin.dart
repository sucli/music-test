/// Jamendo音乐插件
///
/// 基于Jamendo免费API实现的音乐来源插件。
/// Jamendo提供大量CC协议授权的免费音乐。
/// 这是一个完全合法的音乐来源。
library;

import 'package:dio/dio.dart';

import '../models/search_result.dart';
import '../models/song.dart';
import '../models/playlist.dart';
import '../models/lyric_line.dart';
import '../models/source_config.dart';
import 'music_source_plugin.dart';

class JamendoPlugin implements MusicSourcePlugin {
  /// API基础地址
  static const String _baseUrl = 'https://api.jamendo.com/v3';

  /// 默认Client ID（实际使用时应替换为真实的client_id）
  static const String _defaultClientId = 'YOUR_CLIENT_ID';

  /// HTTP请求客户端
  late Dio _dio;

  /// 插件是否已初始化
  bool _isInitialized = false;

  /// 客户端ID
  String _clientId = _defaultClientId;

  @override
  String get name => 'Jamendo';

  @override
  String get id => 'jamendo';

  @override
  bool get isInitialized => _isInitialized;

  /// 初始化插件
  ///
  /// [config] 中的apiKey用于设置Jamendo的client_id。
  @override
  Future<void> initialize(SourceConfig config) async {
    try {
      _clientId = config.apiKey ?? _defaultClientId;

      _dio = Dio(BaseOptions(
        baseUrl: _baseUrl,
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 15),
        headers: {
          'Accept': 'application/json',
        },
      ));

      // 添加响应拦截器，统一处理错误
      _dio.interceptors.add(InterceptorsWrapper(
        onError: (error, handler) {
          print('[JamendoPlugin] 请求错误: ${error.message}');
          handler.next(error);
        },
      ));

      _isInitialized = true;
      print('[JamendoPlugin] Jamendo插件初始化成功');
    } catch (e) {
      _isInitialized = false;
      print('[JamendoPlugin] 初始化失败: $e');
      rethrow;
    }
  }

  /// 搜索歌曲
  ///
  /// 使用 /tracks/ 接口进行搜索。
  /// Jamendo支持全文搜索，结果按相关度排序。
  @override
  Future<SearchResult> search(String keyword, {int page = 1, int pageSize = 30}) async {
    _ensureInitialized();

    try {
      final offset = (page - 1) * pageSize;
      final response = await _dio.get('/tracks/', queryParameters: {
        'client_id': _clientId,
        'format': 'json',
        'limit': pageSize,
        'offset': offset,
        'search': keyword,
        'include': 'musicinfo+stats', // 包含音乐信息和统计数据
        'audioformat': 'mp32', // MP3 320kbps
      });

      final data = response.data;
      if (data == null || data['results'] == null) {
        return SearchResult.empty(sourceId: id);
      }

      final resultsList = data['results'] as List<dynamic>? ?? [];
      final totalCount = data['headers']?['total_count'] ?? resultsList.length;

      final songs = resultsList.map((json) {
        return Song(
          id: json['id']?.toString() ?? '',
          name: json['name'] ?? '',
          artist: json['artist_name'] ?? '',
          album: json['album_name'] ?? '',
          coverUrl: json['image'] ?? json['album_image'],
          duration: _durationFromAudio(json['audio']),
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
      print('[JamendoPlugin] 搜索失败: ${e.message}');
      return SearchResult.empty(sourceId: id);
    } catch (e) {
      print('[JamendoPlugin] 搜索解析失败: $e');
      return SearchResult.empty(sourceId: id);
    }
  }

  /// 获取播放URL
  ///
  /// Jamendo免费API直接提供完整音轨的下载URL。
  /// 所有音乐均为CC协议授权，可免费播放。
  ///
  /// [songId] 曲目ID
  /// 返回可直接播放的音频URL
  @override
  Future<String> getPlayUrl(String songId) async {
    _ensureInitialized();

    try {
      final response = await _dio.get('/tracks/', queryParameters: {
        'client_id': _clientId,
        'format': 'json',
        'id': songId,
        'include': 'musicinfo',
        'audioformat': 'mp32',
      });

      final data = response.data;
      if (data == null || data['results'] == null) {
        throw Exception('获取播放URL失败：无数据');
      }

      final resultsList = data['results'] as List<dynamic>;
      if (resultsList.isEmpty) {
        throw Exception('获取播放URL失败：未找到该曲目');
      }

      final trackData = resultsList.first;
      final audio = trackData['audio'] as Map<String, dynamic>?;
      final url = audio?['download'] as String?;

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

  /// 获取歌词
  ///
  /// Jamendo API不提供歌词功能。
  /// 返回空列表。
  @override
  Future<List<LyricLine>> getLyrics(String songId) async {
    // Jamendo不提供歌词数据
    print('[JamendoPlugin] Jamendo不支持歌词功能');
    return [];
  }

  /// 获取排行榜
  ///
  /// Jamendo API不提供传统排行榜功能。
  /// 返回空列表。
  @override
  Future<List<Song>> getTopList(String listId) async {
    // Jamendo没有传统排行榜
    print('[JamendoPlugin] Jamendo不支持排行榜功能');
    return [];
  }

  /// 获取推荐歌单
  ///
  /// 使用 /playlists/ 接口获取Jamendo推荐歌单。
  /// 返回基于热度排序的公共歌单列表。
  @override
  Future<List<Playlist>> getRecommendPlaylists() async {
    _ensureInitialized();

    try {
      final response = await _dio.get('/playlists/', queryParameters: {
        'client_id': _clientId,
        'format': 'json',
        'limit': 30,
        'order': 'popularity_total', // 按总热度排序
        'include': 'stats',
      });

      final data = response.data;
      if (data == null || data['results'] == null) {
        return [];
      }

      final resultsList = data['results'] as List<dynamic>? ?? [];

      return resultsList.map((json) {
        return Playlist(
          id: json['id']?.toString() ?? '',
          name: json['name'] ?? '',
          description: json['description'] ?? '',
          coverUrl: json['image'] ?? json['cover_image'],
          songCount: json['tracks'] ?? json['track_count'] ?? 0,
          playCount: json['stats']?['rating'] ?? 0,
          creator: json['user']?['name'] ?? '',
          sourceId: id,
        );
      }).toList();
    } on DioException catch (e) {
      print('[JamendoPlugin] 获取推荐歌单失败: ${e.message}');
      return [];
    } catch (e) {
      print('[JamendoPlugin] 推荐歌单解析失败: $e');
      return [];
    }
  }

  /// 从audio对象中解析时长（毫秒）
  int _durationFromAudio(dynamic audio) {
    if (audio is Map<String, dynamic>) {
      final duration = audio['duration'];
      if (duration is int) return duration * 1000; // Jamendo返回秒，转为毫秒
      if (duration is String) {
        return (int.tryParse(duration) ?? 0) * 1000;
      }
    }
    return 0;
  }

  /// 确保插件已初始化
  void _ensureInitialized() {
    if (!_isInitialized) {
      throw StateError('插件 "$name" 尚未初始化，请先调用 initialize()');
    }
  }
}
