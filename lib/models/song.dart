/// 歌曲模型
class Song {
  /// 歌曲ID
  final String id;

  /// 歌曲名称
  final String name;

  /// 歌手名称
  final String artist;

  /// 专辑名称
  final String album;

  /// 专辑封面URL
  final String? coverUrl;

  /// 时长（毫秒）
  final int duration;

  /// 音源插件ID
  final String sourceId;

  /// LRC格式歌词内容（可选）
  final String? lyric;

  /// 播放URL（延迟加载）
  String? _playUrl;

  Song({
    required this.id,
    required this.name,
    required this.artist,
    this.album = '',
    this.coverUrl,
    this.duration = 0,
    required this.sourceId,
    this.lyric,
  });

  /// 从JSON构造
  factory Song.fromJson(Map<String, dynamic> json, {required String sourceId}) {
    return Song(
      id: json['id']?.toString() ?? '',
      name: json['name'] ?? json['title'] ?? '',
      artist: json['artist'] ?? json['artistName'] ?? '',
      album: json['album'] ?? json['albumName'] ?? '',
      coverUrl: json['coverUrl'] ?? json['cover'] ?? json['picUrl'],
      duration: json['duration'] ?? 0,
      sourceId: sourceId,
      lyric: json['lyric'] as String?,
    );
  }

  /// 转换为JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'artist': artist,
      'album': album,
      'coverUrl': coverUrl,
      'duration': duration,
      'sourceId': sourceId,
      'lyric': lyric,
    };
  }

  /// 设置播放URL
  set playUrl(String? url) => _playUrl = url;

  /// 获取播放URL
  String? get playUrl => _playUrl;

  /// 唯一标识（来源+ID）
  String get uniqueKey => '$sourceId:$id';

  @override
  String toString() => 'Song(id: $id, name: $name, artist: $artist)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Song &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          sourceId == other.sourceId;

  @override
  int get hashCode => id.hashCode ^ sourceId.hashCode;
}
