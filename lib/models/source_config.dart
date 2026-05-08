/// 音源 API 类型枚举
///
/// 定义支持的音乐平台类型。
enum ApiType {
  /// 网易云音乐
  netease,

  /// QQ 音乐
  qq,

  /// 酷狗音乐
  kugou,

  /// 自定义音源
  custom,
}

/// 音源配置数据模型
///
/// 定义一个音乐来源平台的配置信息，包括 API 地址和额外参数。
/// 用于支持多音源切换和自定义音源扩展。
class SourceConfig {
  /// 音源唯一标识符
  final String id;

  /// 音源显示名称
  final String name;

  /// 音源图标资源路径或 URL
  final String icon;

  /// API 基础地址
  final String baseUrl;

  /// 是否启用该音源
  final bool isActive;

  /// 音源 API 类型
  final ApiType apiType;

  /// 额外的自定义参数（如 API Key、代理地址等）
  final Map<String, dynamic> extraParams;

  const SourceConfig({
    required this.id,
    required this.name,
    this.icon = '',
    this.baseUrl = '',
    this.isActive = true,
    this.apiType = ApiType.custom,
    this.extraParams = const {},
  });

  /// 从 JSON 字典创建 SourceConfig 实例
  ///
  /// [json] 为包含音源配置信息的字典。
  factory SourceConfig.fromJson(Map<String, dynamic> json) {
    return SourceConfig(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      icon: json['icon'] as String? ?? '',
      baseUrl: json['baseUrl'] as String? ?? '',
      isActive: json['isActive'] as bool? ?? true,
      apiType: _parseApiType(json['apiType'] as String?),
      extraParams: (json['extraParams'] as Map<String, dynamic>?) ?? {},
    );
  }

  /// 将 SourceConfig 实例转换为 JSON 字典
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'icon': icon,
      'baseUrl': baseUrl,
      'isActive': isActive,
      'apiType': apiType.name,
      'extraParams': extraParams,
    };
  }

  /// 创建当前配置的不可变拷贝，并可选择性地覆盖指定字段
  SourceConfig copyWith({
    String? id,
    String? name,
    String? icon,
    String? baseUrl,
    bool? isActive,
    ApiType? apiType,
    Map<String, dynamic>? extraParams,
  }) {
    return SourceConfig(
      id: id ?? this.id,
      name: name ?? this.name,
      icon: icon ?? this.icon,
      baseUrl: baseUrl ?? this.baseUrl,
      isActive: isActive ?? this.isActive,
      apiType: apiType ?? this.apiType,
      extraParams: extraParams ?? this.extraParams,
    );
  }

  /// 从字符串解析 API 类型枚举
  ///
  /// 不识别的类型将回退为 [ApiType.custom]。
  static ApiType _parseApiType(String? value) {
    if (value == null) return ApiType.custom;
    for (final type in ApiType.values) {
      if (type.name == value) return type;
    }
    return ApiType.custom;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SourceConfig &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() =>
      'SourceConfig(id: $id, name: $name, type: ${apiType.name}, active: $isActive)';
}
