/// 网易云音乐插件
///
/// 基于网易云音乐API实现的音乐来源插件。
/// 提供搜索、播放URL、歌词、排行榜、推荐歌单等功能。
///
/// 注意：此插件仅供学习研究使用。
/// API请求可能因反爬虫机制而受限。
library;

import 'package:dio/dio.dart';

import '../models/search_result.dart';
import '../models/song.dart';
import '../models/playlist.dart';
import '../models/lyric_line.dart';
import '../models/source_config.dart';
import 'music_source_plugin.dart';

class NeteaseCloudMusicPlugin implements MusicSourcePlugin {
  /// API基础地址
  static const String _baseUrl = 'https://music.163.com/api';

  /// HTTP请求客户端
  late Dio _dio;

  /// 插件是否已初始化
  bool _isInitialized = false;

  /// 配置信息
  SourceConfig? _config;

  @override
  String get name => '网易云音乐';

  @override
  String get id => 'netease';

  @override
  bool get isInitialized => _isInitialized;

  /// 初始化插件
  ///
  /// 创建Dio实例并配置请求头。
  /// [config] 中的cookie和apiKey可用于认证。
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
          'Referer': 'https://music.163.com',
          'Accept': '*/*',
          if (config.cookie != null) 'Cookie': config.cookie!,
        },
      ));

      // 添加响应拦截器，统一处理错误
      _dio.interceptors.add(InterceptorsWrapper(
        onError: (error, handler) {
          print('[NeteasePlugin] 请求错误: ${error.message}');
          handler.next(error);
        },
      ));

      _isInitialized = true;
      print('[NeteasePlugin] 网易云音乐插件初始化成功');
    } catch (e) {
      _isInitialized = false;
      print('[NeteasePlugin] 初始化失败: $e');
      rethrow;
    }
  }

  /// 搜索歌曲
  ///
  /// 使用 /cloudsearch/get/web 接口进行搜索。
  /// 支持分页，默认每页30条结果。
  @override
  Future<SearchResult> search(String keyword, {int page = 1, int pageSize = 30}) async {
    _ensureInitialized();

    try {
      final offset = (page - 1) * pageSize;
      final response = await _dio.get('/cloudsearch/get/web', queryParameters: {
        's': keyword,
        'type': 1, // 1=单曲
        'limit': pageSize,
        'offset': offset,
        'total': true,
      });

      final data = response.data;
      if (data == null || data['result'] == null) {
        return SearchResult.empty(sourceId: id);
      }

      final result = data['result'];
      final songsJson = result['songs'] as List<dynamic>? ?? [];
      final totalCount = result['songCount'] ?? 0;

      final songs = songsJson.map((json) {
        // 网易云API返回的歌曲结构较深，需要解析
        final artists = (json['ar'] as List<dynamic>?)
                ?.map((a) => a['name']?.toString() ?? '')
                .where((name) => name.isNotEmpty)
                .join(' / ') ??
            '';

        final album = json['al'] as Map<String, dynamic>?;

        return Song(
          id: json['id']?.toString() ?? '',
          name: json['name'] ?? '',
          artist: artists,
          album: album?['name'] ?? '',
          coverUrl: album?['picUrl'],
          duration: json['dt'] ?? 0,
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
      print('[NeteasePlugin] 搜索失败: ${e.message}');
      return SearchResult.empty(sourceId: id);
    } catch (e) {
      print('[NeteasePlugin] 搜索解析失败: $e');
      return SearchResult.empty(sourceId: id);
    }
  }

  /// 获取播放URL
  ///
  /// 使用 /song/enhance/player/url 接口获取歌曲播放链接。
  /// [songId] 歌曲ID
  /// 返回音频文件的直接URL
  @override
  Future<String> getPlayUrl(String songId) async {
    _ensureInitialized();

    try {
      final response = await _dio.get('/song/enhance/player/url', queryParameters: {
        'id': songId,
        'ids': '[$songId]',
        'br': 320000, // 码率320kbps
      });

      final data = response.data;
      if (data == null || data['data'] == null) {
        throw Exception('获取播放URL失败：无数据');
      }

      final dataList = data['data'] as List<dynamic>;
      if (dataList.isEmpty) {
        throw Exception('获取播放URL失败：数据为空');
      }

      final songData = dataList.first;
      final url = songData['url'] as String?;

      if (url == null || url.isEmpty) {
        throw Exception('获取播放URL失败：URL为空，可能需要VIP或版权限制');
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
  /// 使用 /song/lyric 接口获取歌词。
  /// [songId] 歌曲ID
  /// 返回解析后的歌词行列表
  @override
  Future<List<LyricLine>> getLyrics(String songId) async {
    _ensureInitialized();

    try {
      final response = await _dio.get('/song/lyric', queryParameters: {
        'id': songId,
        'lv': 1, // 网易云歌词版本
        'tv': 1, // 翻译歌词版本
      });

      final data = response.data;
      if (data == null || data['lrc'] == null) {
        return [];
      }

      // 解析原始歌词
      final lrcContent = data['lrc']['lyric'] as String? ?? '';
      final lyrics = LyricLine.parseLrc(lrcContent);

      // 尝试合并翻译歌词
      final tlyricContent = data['tlyric']?['lyric'] as String?;
      if (tlyricContent != null && tlyricContent.isNotEmpty) {
        final translationLines = LyricLine.parseLrc(tlyricContent);
        final translationMap = <int, String>{};
        for (final line in translationLines) {
          translationMap[line.timestamp] = line.text;
        }
        // 为对应的歌词行添加翻译
        for (int i = 0; i < lyrics.length; i++) {
          final translation = translationMap[lyrics[i].timestamp];
          if (translation != null) {
            lyrics[i] = LyricLine(
              timestamp: lyrics[i].timestamp,
              text: lyrics[i].text,
              translation: translation,
            );
          }
        }
      }

      return lyrics;
    } on DioException catch (e) {
      print('[NeteasePlugin] 获取歌词失败: ${e.message}');
      return [];
    } catch (e) {
      print('[NeteasePlugin] 歌词解析失败: $e');
      return [];
    }
  }

  /// 获取排行榜歌曲
  ///
  /// 使用 /playlist/detail 接口获取排行榜详情。
  /// [listId] 排行榜歌单ID（如：19723756=飙升榜）
  /// 返回排行榜中的歌曲列表
  @override
  Future<List<Song>> getTopList(String listId) async {
    _ensureInitialized();

    try {
      final response = await _dio.get('/playlist/detail', queryParameters: {
        'id': listId,
      });

      final data = response.data;
      if (data == null || data['playlist'] == null) {
        return [];
      }

      final playlist = data['playlist'];
      final tracks = playlist['tracks'] as List<dynamic>? ?? [];

      return tracks.map((json) {
        final artists = (json['ar'] as List<dynamic>?)
                ?.map((a) => a['name']?.toString() ?? '')
                .where((name) => name.isNotEmpty)
                .join(' / ') ??
            '';

        final album = json['al'] as Map<String, dynamic>?;

        return Song(
          id: json['id']?.toString() ?? '',
          name: json['name'] ?? '',
          artist: artists,
          album: album?['name'] ?? '',
          coverUrl: album?['picUrl'],
          duration: json['dt'] ?? 0,
          sourceId: id,
        );
      }).toList();
    } on DioException catch (e) {
      print('[NeteasePlugin] 获取排行榜失败: ${e.message}');
      return [];
    } catch (e) {
      print('[NeteasePlugin] 排行榜解析失败: $e');
      return [];
    }
  }

  /// 获取推荐歌单
  ///
  /// 使用 /personalized/playlist 接口获取个性化推荐歌单。
  /// 返回推荐歌单列表
  @override
  Future<List<Playlist>> getRecommendPlaylists() async {
    _ensureInitialized();

    try {
      final response = await _dio.get('/personalized/playlist', queryParameters: {
        'limit': 30,
      });

      final data = response.data;
      if (data == null || data['result'] == null) {
        return [];
      }

      final results = data['result'] as List<dynamic>? ?? [];

      return results.map((json) {
        return Playlist(
          id: json['id']?.toString() ?? '',
          name: json['name'] ?? '',
          description: json['description'] ?? '',
          coverUrl: json['picUrl'],
          songCount: json['trackCount'] ?? 0,
          playCount: json['playCount'] ?? 0,
          creator: json['creator']?['nickname'] ?? '',
          sourceId: id,
        );
      }).toList();
    } on DioException catch (e) {
      print('[NeteasePlugin] 获取推荐歌单失败: ${e.message}');
      return [];
    } catch (e) {
      print('[NeteasePlugin] 推荐歌单解析失败: $e');
      return [];
    }
  }

  /// 确保插件已初始化
  void _ensureInitialized() {
    if (!_isInitialized) {
      throw StateError('插件 "$name" 尚未初始化，请先调用 initialize()');
    }
  }
}
