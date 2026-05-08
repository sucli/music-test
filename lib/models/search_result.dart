import 'song.dart';

/// 搜索结果数据模型
///
/// 表示从某个音源获取的搜索结果，包含歌曲列表和分页信息。
class SearchResult {
  /// 搜索到的歌曲列表
  final List<Song> songs;

  /// 搜索结果总数（用于分页）
  final int totalCount;

  /// 搜索来源名称（如：netease、qq、kugou）
  final String sourceName;

  /// 是否还有更多结果（用于分页加载）
  final bool hasMore;

  const SearchResult({
    this.songs = const [],
    this.totalCount = 0,
    this.sourceName = '',
    this.hasMore = false,
  });

  /// 从 JSON 字典创建 SearchResult 实例
  ///
  /// [json] 为包含搜索结果信息的字典。
  factory SearchResult.fromJson(Map<String, dynamic> json) {
    final songList = (json['songs'] as List<dynamic>?)
            ?.map((e) => Song.fromJson(e as Map<String, dynamic>))
            .toList() ??
        [];

    return SearchResult(
      songs: songList,
      totalCount: json['totalCount'] as int? ?? 0,
      sourceName: json['sourceName'] as String? ?? '',
      hasMore: json['hasMore'] as bool? ?? false,
    );
  }

  /// 将 SearchResult 实例转换为 JSON 字典
  Map<String, dynamic> toJson() {
    return {
      'songs': songs.map((s) => s.toJson()).toList(),
      'totalCount': totalCount,
      'sourceName': sourceName,
      'hasMore': hasMore,
    };
  }

  /// 搜索结果中的歌曲数量
  int get count => songs.length;

  /// 是否有搜索结果
  bool get isEmpty => songs.isEmpty;

  /// 创建空的搜索结果
  factory SearchResult.empty({String sourceName = ''}) {
    return SearchResult(sourceName: sourceName);
  }

  /// 合并另一个搜索结果（用于多音源聚合搜索）
  ///
  /// [other] 为要合并的搜索结果，返回合并后的新实例。
  SearchResult merge(SearchResult other) {
    return SearchResult(
      songs: [...songs, ...other.songs],
      totalCount: totalCount + other.totalCount,
      sourceName: sourceName.isEmpty
          ? other.sourceName
          : '$sourceName, ${other.sourceName}',
      hasMore: hasMore || other.hasMore,
    );
  }

  @override
  String toString() =>
      'SearchResult(source: $sourceName, count: $count, total: $totalCount)';
}
