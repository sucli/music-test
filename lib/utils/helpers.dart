/// 工具函数
///
/// 提供应用中常用的辅助工具函数，包括格式化、
/// URL处理等功能。
library;

import 'constants.dart';

/// 格式化时长为 mm:ss 格式
///
/// [duration] 要格式化的时长
///
/// 返回格式化后的字符串，如 "03:45"、"1:02:30"
String formatDuration(Duration duration) {
  final hours = duration.inHours;
  final minutes = duration.inMinutes.remainder(60);
  final seconds = duration.inSeconds.remainder(60);

  if (hours > 0) {
    return '$hours:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }
  return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
}

/// 格式化数字为中文友好格式
///
/// [number] 要格式化的数字
///
/// 返回格式化后的字符串：
/// - 小于10000直接返回原数字字符串
/// - 大于等于10000则格式化为 "X.X万"
///
/// 示例：
/// - 888 -> "888"
/// - 12345 -> "1.2万"
/// - 100000 -> "10.0万"
String formatNumber(int number) {
  if (number < 10000) {
    return number.toString();
  }
  final double万 = number / 10000;
  // 保留一位小数，但去掉末尾的0
  final formatted = 万.toStringAsFixed(1);
  // 去掉末尾的 ".0"
  if (formatted.endsWith('.0')) {
    return '${formatted.substring(0, formatted.length - 2)}万';
  }
  return '${formatted}万';
}

/// 获取歌曲封面URL
///
/// [url] 原始封面URL，可能为null
///
/// 如果URL为null或空，返回默认占位图URL；
/// 否则返回原始URL。
String getCoverUrl(String? url) {
  if (url == null || url.trim().isEmpty) {
    return AppConstants.placeholderCoverUrl;
  }
  return url;
}

/// 检查字符串是否为有效的URL
///
/// [str] 要检查的字符串
///
/// 如果字符串以 http:// 或 https:// 开头且包含至少一个"."，
/// 则认为是有效的URL。
bool isUrl(String str) {
  if (str.trim().isEmpty) return false;
  final trimmed = str.trim().toLowerCase();
  if (!trimmed.startsWith('http://') && !trimmed.startsWith('https://')) {
    return false;
  }
  // 检查是否包含域名部分
  final uri = Uri.tryParse(trimmed);
  if (uri == null) return false;
  return uri.hasAuthority && uri.host.contains('.');
}

/// 将毫秒转换为 Duration
///
/// [milliseconds] 毫秒数
Duration millisecondsToDuration(int milliseconds) {
  return Duration(milliseconds: milliseconds);
}

/// 将秒转换为 Duration
///
/// [seconds] 秒数
Duration secondsToDuration(int seconds) {
  return Duration(seconds: seconds);
}

/// 生成随机ID
///
/// 返回基于时间戳和随机数的唯一ID字符串。
String createUniqueId() {
  return '${DateTime.now().millisecondsSinceEpoch}_${_randomString(8)}';
}

/// 生成指定长度的随机字符串
String _randomString(int length) {
  const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
  final random = DateTime.now().microsecondsSinceEpoch;
  final result = StringBuffer();
  var value = random;
  for (var i = 0; i < length; i++) {
    result.write(chars[value % chars.length]);
    value ~/= chars.length;
  }
  return result.toString();
}

/// 限制字符串长度，超出部分用省略号代替
///
/// [text] 原始字符串
/// [maxLength] 最大长度
///
/// 如果字符串长度超过maxLength，则截断并添加"..."。
String truncateText(String text, int maxLength) {
  if (text.length <= maxLength) return text;
  return '${text.substring(0, maxLength)}...';
}

/// 安全地将动态值转换为字符串
///
/// [value] 要转换的值
/// [defaultValue] 转换失败时的默认值
String safeToString(dynamic value, {String defaultValue = ''}) {
  if (value == null) return defaultValue;
  return value.toString();
}
