/// 音源插件抽象基类
///
/// 所有音乐来源插件必须实现此接口。
/// 插件通过统一的接口提供搜索、播放、歌词等功能。
library;

import '../models/search_result.dart';
import '../models/song.dart';
import '../models/playlist.dart';
import '../models/lyric_line.dart';
import '../models/source_config.dart';

abstract class MusicSourcePlugin {
  /// 插件名称（用于显示）
  String get name;

  /// 插件唯一标识符
  String get id;

  /// 插件是否已初始化
  bool get isInitialized;

  /// 初始化插件，传入配置信息
  ///
  /// [config] 包含API密钥、Cookie等配置信息
  /// 必须在使用插件的其他方法之前调用
  Future<void> initialize(SourceConfig config);

  /// 搜索歌曲
  ///
  /// [keyword] 搜索关键词
  /// [page] 页码，从1开始
  /// [pageSize] 每页大小，默认30
  ///
  /// 返回 [SearchResult] 包含搜索结果列表
  Future<SearchResult> search(String keyword, {int page = 1, int pageSize = 30});

  /// 获取歌曲播放URL
  ///
  /// [songId] 歌曲ID
  ///
  /// 返回可直接播放的音频流URL
  Future<String> getPlayUrl(String songId);

  /// 获取歌词
  ///
  /// [songId] 歌曲ID
  ///
  /// 返回按时间排序的歌词行列表
  Future<List<LyricLine>> getLyrics(String songId);

  /// 获取排行榜歌曲
  ///
  /// [listId] 排行榜ID
  ///
  /// 返回排行榜中的歌曲列表
  Future<List<Song>> getTopList(String listId);

  /// 获取推荐歌单
  ///
  /// 返回推荐歌单列表
  Future<List<Playlist>> getRecommendPlaylists();
}
