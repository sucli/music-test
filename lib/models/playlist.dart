import 'song.dart';

/// 歌单模型
class Playlist {
  /// 歌单ID
  final String id;

  /// 歌单名称
  final String name;

  /// 歌单描述
  final String description;

  /// 封面URL
  final String? coverUrl;

  /// 歌曲列表
  final List<Song> songs;

  /// 歌曲数量
  final int songCount;

  /// 播放量
  final int playCount;

  /// 创建者名称
  final String creator;

  /// 音源插件ID
  final String sourceId;

  Playlist({
    required this.id,
    required this.name,
    this.description = '',
    this.coverUrl,
    this.songs = const [],
    this.songCount = 0,
    this.playCount = 0,
    this.creator = '',
    required this.sourceId,
  });

  /// 从JSON构造
  factory Playlist.fromJson(Map<String, dynamic> json, {required String sourceId}) {
    final songList = (json['songs'] as List<dynamic>?)
            ?.map((s) => Song.fromJson(s as Map<String, dynamic>, sourceId: sourceId))
            .toList() ??
        [];

    return Playlist(
      id: json['id']?.toString() ?? '',
      name: json['name'] ?? '',
      description: json['description'] ?? '',
      coverUrl: json['coverUrl'] ?? json['cover'] ?? json['picUrl'],
      songs: songList,
      songCount: json['songCount'] ?? songList.length,
      playCount: json['playCount'] ?? 0,
      creator: json['creator'] ?? json['creatorName'] ?? '',
      sourceId: sourceId,
    );
  }

  /// 转换为JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'coverUrl': coverUrl,
      'songCount': songCount,
      'playCount': playCount,
      'creator': creator,
      'sourceId': sourceId,
    };
  }

  @override
  String toString() => 'Playlist(id: $id, name: $name, songs: ${songs.length})';
}
