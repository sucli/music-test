/// 均衡器服务
///
/// 封装 just_audio 的 AndroidEqualizer，提供均衡器控制功能。
/// 支持5个频率频段的增益调节，并提供多种预设方案。
/// 在不支持均衡器的平台（iOS、Web、桌面）上提供安全的空操作。
library;

import 'package:just_audio/just_audio.dart';
import 'package:flutter/foundation.dart';

/// 均衡器预设数据
///
/// 预设名称与对应的5个频段增益值（单位：dB）。
/// 频段顺序：60Hz, 230Hz, 910Hz, 3.6kHz, 14kHz
class EqualizerPresets {
  EqualizerPresets._();

  /// 预定义的均衡器预设
  static const Map<String, List<double>> presets = {
    '自定义': [0, 0, 0, 0, 0],
    '流行': [-1, 2, 4, 2, -1],
    '摇滚': [4, 2, -1, -2, 4],
    '古典': [3, 1, -1, 0, 3],
    '爵士': [2, 4, 0, 2, -2],
    '人声': [-2, -1, 3, 4, 2],
  };

  /// 频率标签（单位：Hz 或 kHz）
  static const List<String> frequencyLabels = [
    '60Hz',
    '230Hz',
    '910Hz',
    '3.6kHz',
    '14kHz',
  ];
}

/// 均衡器服务
///
/// 管理 just_audio 的 AndroidEqualizer 实例，提供均衡器控制方法。
/// 在不支持的平台上，所有方法均为空操作。
class EqualizerService {
  /// 内部均衡器实例（仅 Android 支持）
  AndroidEqualizer? _androidEqualizer;

  /// 当前各频段增益值（dB）
  List<double> _currentGains = [0, 0, 0, 0, 0];

  /// 当前选择的预设名称
  String _currentPresetName = '自定义';

  /// 是否为支持的平台（Android）
  bool _isSupported = false;

  /// 获取均衡器是否可用
  bool get isSupported => _isSupported;

  /// 获取当前预设名称
  String get currentPresetName => _currentPresetName;

  /// 获取当前各频段增益值
  List<double> get currentGains => List.unmodifiable(_currentGains);

  /// 初始化均衡器服务
  ///
  /// 通过传入的 AudioPlayer 实例创建 AndroidEqualizer。
  /// 在非 Android 平台上，仅初始化增益数组，均衡器操作为空操作。
  void init(AudioPlayer player) {
    try {
      _androidEqualizer = player.androidEqualizer;
      _isSupported = true;
      debugPrint('[EqualizerService] 均衡器已初始化（Android 平台）');
    } catch (e) {
      _isSupported = false;
      debugPrint('[EqualizerService] 均衡器初始化失败或不支持当前平台: $e');
    }
  }

  /// 设置指定频段的增益值
  ///
  /// [bandIndex] 频段索引（0-4）
  /// [gain] 增益值，范围 -12dB 到 12dB
  ///
  /// 在不支持的平台上为空操作。
  Future<void> setBandGain(int bandIndex, double gain) async {
    if (bandIndex < 0 || bandIndex >= 5) {
      debugPrint('[EqualizerService] 无效的频段索引: $bandIndex');
      return;
    }

    // 将增益值限制在 -12 到 12 dB 范围内
    final clampedGain = gain.clamp(-12.0, 12.0);
    _currentGains[bandIndex] = clampedGain;

    if (!_isSupported || _androidEqualizer == null) {
      debugPrint('[EqualizerService] 平台不支持均衡器，已记录增益值: '
          '频段$bandIndex = ${clampedGain}dB');
      return;
    }

    try {
      // 获取均衡器参数设置
      final parameters = await _androidEqualizer!.parameters;
      if (bandIndex < parameters.numberOfBands) {
        final band = parameters.bands[bandIndex];
        await band.setGain(clampedGain);
        debugPrint('[EqualizerService] 频段$bandIndex增益已设置为: ${clampedGain}dB');
      } else {
        debugPrint('[EqualizerService] 频段索引超出范围: $bandIndex '
            '(最大: ${parameters.numberOfBands - 1})');
      }
    } catch (e) {
      debugPrint('[EqualizerService] 设置频段增益失败: $e');
    }
  }

  /// 获取指定预设的增益值
  ///
  /// [presetName] 预设名称
  /// 返回对应的增益值列表，如果预设不存在则返回全0值。
  List<double> getPreset(String presetName) {
    return EqualizerPresets.presets[presetName] ?? [0, 0, 0, 0, 0];
  }

  /// 应用预设
  ///
  /// [presetName] 预设名称，必须是预定义的预设之一。
  /// 会自动将所有频段设置为预设值。
  Future<void> applyPreset(String presetName) async {
    final gains = getPreset(presetName);
    _currentPresetName = presetName;
    _currentGains = List.from(gains);

    for (int i = 0; i < gains.length; i++) {
      await setBandGain(i, gains[i]);
    }

    debugPrint('[EqualizerService] 预设已应用: $presetName');
  }

  /// 获取当前所有频段的增益值
  ///
  /// 返回当前各频段增益值的列表副本。
  List<double> getCurrentGains() {
    return List.unmodifiable(_currentGains);
  }

  /// 重置所有频段为0dB
  Future<void> resetAll() async {
    await applyPreset('自定义');
  }

  /// 获取 AndroidEqualizer 实例（供 UI 绑定使用）
  AndroidEqualizer? get androidEqualizer => _androidEqualizer;

  /// 获取所有可用预设名称
  List<String> get availablePresets => EqualizerPresets.presets.keys.toList();

  /// 释放资源
  void dispose() {
    _androidEqualizer = null;
    _isSupported = false;
    debugPrint('[EqualizerService] 资源已释放');
  }
}
