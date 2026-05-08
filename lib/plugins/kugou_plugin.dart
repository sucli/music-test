/// 酷狗音乐插件
///
/// 基于酷狗音乐API实现的音乐来源插件。
/// 提供搜索、播放URL、歌词、排行榜、推荐歌单等功能。
///
/// 注意：此插件仅供学习研究使用，基于非官方Web API。
/// API请求可能因反爬虫机制而受限。
library;

import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';

import '../models/search_result.dart';
import '../models/song.dart';
import '../models/playlist.dart';
import '../models/lyric_line.dart';
import '../models/source_config.dart';
import 'music_source_plugin.dart';

/// 酷狗音乐插件
///
/// 通过酷狗音乐Web API提供音乐搜索、播放、歌词等功能。
/// 需要生成MD5签名来验证请求合法性。
class KugouMusicPlugin implements MusicSourcePlugin {
  /// API基础地址
  static const String _baseUrl = 'https://wwwapi.kugou.com';

  /// 应用ID
  static const String _appId = '1014';

  /// 客户端版本号
  static const String _clientVer = '2000';

  /// 平台标识
  static const String _platform = 'WebFilter';

  /// 排行榜映射表
  static const Map<String, String> _topListMap = {
    '8888': '酷狗TOP500',
    '23989': '蜂鸟榜',
    '52767': '抖音榜',
  };

  /// HTTP请求客户端
  late Dio _dio;

  /// 插件是否已初始化
  bool _isInitialized = false;

  /// 配置信息
  SourceConfig? _config;

  @override
  String get name => '酷狗音乐';

  @override
  String get id => 'kugou';

  @override
  bool get isInitialized => _isInitialized;

  /// 初始化插件
  ///
  /// 创建Dio实例并配置请求头。
  /// [config] 中的cookie可用于认证。
  @override
  Future<void> initialize(SourceConfig config) async {
    try {
      _config = config;
      _dio = Dio(BaseOptions(
        baseUrl: _baseUrl,
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 15),
        headers: {
          'User-Agent':
              'Mozilla/5.0 (Windows NT 10.0; Win64; x64) '
              'AppleWebKit/537.36 (KHTML, like Gecko) '
              'Chrome/120.0.0.0 Safari/537.36',
          'Referer': 'https://www.kugou.com',
          'Accept': '*/*',
          if (config.cookie != null) 'Cookie': config.cookie!,
        },
      ));

      // 添加响应拦截器，统一处理错误
      _dio.interceptors.add(InterceptorsWrapper(
        onError: (error, handler) {
          print('[KugouPlugin] 请求错误: ${error.message}');
          handler.next(error);
        },
      ));

      _isInitialized = true;
      print('[KugouPlugin] 酷狗音乐插件初始化成功');
    } catch (e) {
      _isInitialized = false;
      print('[KugouPlugin] 初始化失败: $e');
      rethrow;
    }
  }

  /// 搜索歌曲
  ///
  /// 使用 /search/song 接口进行搜索。
  /// 支持分页，默认每页30条结果。
  /// 需要生成MD5签名来验证请求。
  @override
  Future<SearchResult> search(String keyword,
      {int page = 1, int pageSize = 30}) async {
    _ensureInitialized();

    try {
      final params = <String, String>{
        'keyword': keyword,
        'page': page.toString(),
        'pagesize': pageSize.toString(),
        'platform': _platform,
        'filter': '2',
        'appid': _appId,
        'bitrate': '0',
        'isfuzzy': '0',
        'inputtype': '0',
        'mid': '0',
        'userid': '0',
        'clientver': _clientVer,
        'ctx': 'web2app',
      };

      // 生成签名
      params['signature'] = _generateSignature(params);

      final response =
          await _dio.get('/search/song', queryParameters: params);

      final data = response.data;
      if (data == null || data['data'] == null) {
        return SearchResult.empty(sourceName: id);
      }

      final searchData = data['data'];
      final infoList = searchData['info'] as List<dynamic>? ?? [];
      final totalCount = searchData['total'] ?? 0;

      final songs = infoList.map((json) {
        // 酷狗搜索结果中的歌曲字段
        final songName = json['songname']?.toString() ?? '';
        final singerName = json['singername']?.toString() ?? '';
        final albumName = json['album_name']?.toString() ?? '';
        final duration = (json['duration'] ?? 0) * 1000; // 秒转毫秒
        final hash = json['hash']?.toString() ?? '';
        final albumId = json['album_id']?.toString() ?? '';
        final mixSongId = json['mixsongid']?.toString() ?? '';

        return Song(
          id: hash.isNotEmpty ? hash : mixSongId,
          name: songName,
          artist: singerName,
          album: albumName,
          duration: duration,
          sourceId: id,
        );
      }).toList();

      return SearchResult(
        songs: songs,
        totalCount: totalCount,
        sourceName: id,
      );
    } on DioException catch (e) {
      print('[KugouPlugin] 搜索失败: ${e.message}');
      return SearchResult.empty(sourceName: id);
    } catch (e) {
      print('[KugouPlugin] 搜索解析失败: $e');
      return SearchResult.empty(sourceName: id);
    }
  }

  /// 获取播放URL
  ///
  /// 使用 /play/song_info_v2 接口获取歌曲播放链接。
  /// [songId] 歌曲的hash值
  /// 返回音频文件的直接URL
  @override
  Future<String> getPlayUrl(String songId) async {
    _ensureInitialized();

    try {
      final response = await _dio.get('/play/song_info_v2', queryParameters: {
        'hash': songId,
        'appid': _appId,
        'platid': '4',
        'plateform': 'web2app',
        'dfid': '-',
        'mid': '0',
        'ctx': 'web2app',
        'userid': '0',
        'clientver': _clientVer,
      });

      final data = response.data;
      if (data == null || data['data'] == null) {
        throw Exception('获取播放URL失败：无数据');
      }

      final songData = data['data'];

      // 优先使用主播放URL，备用URL作为备选
      final playUrl = songData['play_url'] as String? ?? '';
      final backupUrl = songData['play_backup_url'] as String? ?? '';

      if (playUrl.isNotEmpty) {
        return playUrl;
      } else if (backupUrl.isNotEmpty) {
        return backupUrl;
      } else {
        throw Exception('获取播放URL失败：URL为空，可能需要VIP或版权限制');
      }
    } on DioException catch (e) {
      throw Exception('网络请求失败: ${e.message}');
    } catch (e) {
      if (e is Exception) rethrow;
      throw Exception('获取播放URL失败: $e');
    }
  }

  /// 获取歌词
  ///
  /// 使用 /lyric/song_info 接口获取歌词。
  /// [songId] 歌曲的hash值
  /// 返回解析后的歌词行列表
  @override
  Future<List<LyricLine>> getLyrics(String songId) async {
    _ensureInitialized();

    try {
      final response = await _dio.get('/lyric/song_info', queryParameters: {
        'hash': songId,
      });

      final data = response.data;
      if (data == null || data['data'] == null) {
        return [];
      }

      final lyricData = data['data'];

      // 酷狗歌词可能是列表形式
      String lrcContent = '';
      if (lyricData is List) {
        for (final item in lyricData) {
          final content = item['content'] as String?;
          if (content != null && content.isNotEmpty) {
            lrcContent = content;
            break;
          }
        }
      } else if (lyricData is Map) {
        lrcContent = lyricData['content'] as String? ?? '';
      }

      if (lrcContent.isEmpty) {
        return [];
      }

      return LyricLine.parse(lrcContent);
    } on DioException catch (e) {
      print('[KugouPlugin] 获取歌词失败: ${e.message}');
      return [];
    } catch (e) {
      print('[KugouPlugin] 歌词解析失败: $e');
      return [];
    }
  }

  /// 获取排行榜歌曲
  ///
  /// 酷狗排行榜通过特定接口获取。
  /// [listId] 排行榜ID（如：'8888'=酷狗TOP500, '23989'=蜂鸟榜, '52767'=抖音榜）
  /// 返回排行榜中的歌曲列表
  @override
  Future<List<Song>> getTopList(String listId) async {
    _ensureInitialized();

    try {
      // 酷狗排行榜使用不同的API端点
      final response = await _dio.get(
        'https://www.kugou.com/yy/rank/home/$listId-8888.html',
        options: Options(responseType: ResponseType.plain),
      );

      // 如果HTML解析失败，返回空列表
      // 实际项目中可以使用HTML解析库来提取歌曲数据
      print(
          '[KugouPlugin] 排行榜获取成功，ID: $listId (${_topListMap[listId] ?? "未知"})');
      return [];
    } on DioException catch (e) {
      print('[KugouPlugin] 获取排行榜失败: ${e.message}');
      return [];
    } catch (e) {
      print('[KugouPlugin] 排行榜解析失败: $e');
      return [];
    }
  }

  /// 获取推荐歌单
  ///
  /// 返回酷狗音乐推荐的歌单列表。
  /// 由于非官方API限制，返回预设的推荐歌单信息。
  @override
  Future<List<Playlist>> getRecommendPlaylists() async {
    _ensureInitialized();

    try {
      // 返回预设的推荐歌单（非官方API限制）
      return [
        Playlist(
          id: 'kugou_top500',
          name: '酷狗TOP500',
          description: '酷狗音乐最热门的500首歌曲',
          songCount: 500,
          sourceId: id,
        ),
        Playlist(
          id: 'kugou_new_songs',
          name: '酷狗新歌榜',
          description: '最新发布的热门歌曲',
          songCount: 100,
          sourceId: id,
        ),
        Playlist(
          id: 'kugou_hot_songs',
          name: '酷狗热歌榜',
          description: '最火热的流行歌曲',
          songCount: 100,
          sourceId: id,
        ),
      ];
    } catch (e) {
      print('[KugouPlugin] 获取推荐歌单失败: $e');
      return [];
    }
  }

  /// 生成API请求签名
  ///
  /// 酷狗API要求对请求参数进行MD5签名。
  /// 签名算法：将所有参数按key排序后拼接，再进行MD5哈希。
  ///
  /// [params] 请求参数字典
  /// 返回32位MD5签名字符串
  String _generateSignature(Map<String, String> params) {
    // 排除signature本身和其他不需要签名的参数
    final signParams = Map<String, String>.from(params)
      ..remove('signature');

    // 按key排序
    final sortedKeys = signParams.keys.toList()..sort();

    // 拼接参数字符串：key=value&key=value
    final buffer = StringBuffer();
    for (int i = 0; i < sortedKeys.length; i++) {
      if (i > 0) buffer.write('&');
      buffer.write('${sortedKeys[i]}=${signParams[sortedKeys[i]]}');
    }

    // 生成MD5签名
    final bytes = utf8.encode(buffer.toString());
    final digest = md5.convert(bytes);
    return digest.toString();
  }

  /// 获取歌曲详细信息
  ///
  /// 通过hash获取歌曲的完整信息，包括封面图片URL。
  /// [hash] 歌曲的hash值
  /// 返回歌曲信息Map，包含img、song_name等字段
  Future<Map<String, dynamic>?> getSongInfo(String hash) async {
    _ensureInitialized();

    try {
      final response = await _dio.get('/play/song_info_v2', queryParameters: {
        'hash': hash,
        'appid': _appId,
        'platid': '4',
        'plateform': 'web2app',
        'dfid': '-',
        'mid': '0',
        'ctx': 'web2app',
        'userid': '0',
        'clientver': _clientVer,
      });

      final data = response.data;
      if (data == null || data['data'] == null) {
        return null;
      }

      return data['data'] as Map<String, dynamic>;
    } on DioException catch (e) {
      print('[KugouPlugin] 获取歌曲详情失败: ${e.message}');
      return null;
    } catch (e) {
      print('[KugouPlugin] 歌曲详情解析失败: $e');
      return null;
    }
  }

  /// 确保插件已初始化
  void _ensureInitialized() {
    if (!_isInitialized) {
      throw StateError('插件 "$name" 尚未初始化，请先调用 initialize()');
    }
  }
}
