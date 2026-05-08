/// 歌词行数据模型
///
/// 表示歌词中的一行，包含时间戳和文本内容。
/// 支持标准 LRC 格式的解析。
class LyricLine {
  /// 歌词行对应的播放时间点
  final Duration time;

  /// 歌词文本内容
  final String text;

  /// 歌词翻译文本（可选）
  final String? translation;

  const LyricLine({
    required this.time,
    required this.text,
    this.translation,
  });

  /// 从毫秒数创建 LyricLine 实例
  ///
  /// [milliseconds] 为歌词行对应的时间点（毫秒），
  /// [text] 为歌词文本内容。
  factory LyricLine.fromMilliseconds(int milliseconds, String text) {
    return LyricLine(
      time: Duration(milliseconds: milliseconds),
      text: text,
    );
  }

  /// 解析标准 LRC 格式的歌词内容
  ///
  /// [lrcContent] 为完整的 LRC 歌词文本，支持以下格式：
  /// - `[mm:ss.xx] 歌词文本`
  /// - `[mm:ss.xxx] 歌词文本`
  /// - `[mm:ss] 歌词文本`
  ///
  /// 返回按时间排序的 LyricLine 列表。
  /// 无法解析的行将被忽略。
  static List<LyricLine> parse(String lrcContent) {
    final lines = <LyricLine>[];
    final regex = RegExp(r'\[(\d{2}):(\d{2})[.:](\d{2,3})\]\s*(.*)');

    for (final line in lrcContent.split('\n')) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) continue;

      // 支持一行多个时间标签，如 [01:00.00][02:00.00] 歌词
      final multiTimeRegex = RegExp(r'\[(\d{2}):(\d{2})[.:](\d{2,3})\]');
      final matches = multiTimeRegex.allMatches(trimmed);
      if (matches.isEmpty) continue;

      // 提取最后一个标签之后的文本作为歌词内容
      final lastMatch = matches.last;
      final text = trimmed.substring(lastMatch.end).trim();

      for (final match in matches) {
        final minutes = int.parse(match.group(1)!);
        final seconds = int.parse(match.group(2)!);
        final rawMilli = match.group(3)!;

        // 统一处理两位和三位毫秒
        final milliseconds = rawMilli.length == 2
            ? int.parse(rawMilli) * 10
            : int.parse(rawMilli);

        final totalMs =
            minutes * 60 * 1000 + seconds * 1000 + milliseconds;

        lines.add(LyricLine(
          time: Duration(milliseconds: totalMs),
          text: text,
        ));
      }
    }

    // 按时间升序排序
    lines.sort((a, b) => a.time.compareTo(b.time));

    return lines;
  }

  /// 时间的毫秒表示
  int get timeMs => time.inMilliseconds;

  /// 时间的格式化显示（分:秒.毫秒）
  String get formattedTime {
    final minutes = time.inMinutes;
    final seconds = time.inSeconds % 60;
    final ms = time.inMilliseconds % 1000;
    return '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}.'
        '${ms.toString().padLeft(3, '0')}';
  }

  /// 是否为空行（无歌词文本）
  bool get isEmpty => text.trim().isEmpty;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LyricLine &&
          runtimeType == other.runtimeType &&
          time == other.time &&
          text == other.text;

  @override
  int get hashCode => time.hashCode ^ text.hashCode;

  @override
  String toString() => 'LyricLine(time: $formattedTime, text: $text)';
}
