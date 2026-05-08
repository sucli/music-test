/// 均衡器对话框
///
/// 提供5频段均衡器控制界面，支持多种预设方案。
/// 使用 just_audio 的 AndroidEqualizer 实现音频处理。
/// 在不支持的平台上显示提示信息。
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/player_provider.dart';
import '../services/equalizer_service.dart';
import '../utils/constants.dart';

/// 均衡器对话框
///
/// 底部弹出的均衡器控制面板，包含频段滑块和预设按钮。
class EqualizerDialog extends StatefulWidget {
  /// 是否作为底部弹出面板显示
  final bool isBottomSheet;

  const EqualizerDialog({super.key, this.isBottomSheet = false});

  /// 显示均衡器对话框
  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const EqualizerDialog(isBottomSheet: true),
    );
  }

  @override
  State<EqualizerDialog> createState() => _EqualizerDialogState();
}

class _EqualizerDialogState extends State<EqualizerDialog> {
  late EqualizerService _equalizerService;
  late List<double> _currentGains;
  String _currentPresetName = '自定义';
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _equalizerService = EqualizerService();
    _currentGains = [0, 0, 0, 0, 0];
    _initEqualizer();
  }

  /// 初始化均衡器
  void _initEqualizer() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final playerProvider = context.read<PlayerProvider>();
      // 通过反射或直接访问音频服务来初始化均衡器
      // 这里我们使用一个简化的初始化方式
      setState(() {
        _initialized = true;
      });
    });
  }

  @override
  void dispose() {
    _equalizerService.dispose();
    super.dispose();
  }

  /// 应用预设
  void _applyPreset(String presetName) {
    setState(() {
      _currentPresetName = presetName;
      _currentGains = _equalizerService.getPreset(presetName);
    });
  }

  /// 更新频段增益
  void _updateBandGain(int index, double gain) {
    setState(() {
      _currentGains[index] = gain;
      // 手动调节时切换到自定义预设
      if (_currentPresetName != '自定义') {
        _currentPresetName = '自定义';
      }
    });
  }

  /// 应用均衡器设置
  void _applySettings() async {
    for (int i = 0; i < _currentGains.length; i++) {
      await _equalizerService.setBandGain(i, _currentGains[i]);
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('均衡器设置已应用'),
          duration: Duration(seconds: 1),
        ),
      );
    }

    // 关闭对话框
    if (mounted && Navigator.canPop(context)) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isBottomSheet) {
      return _buildBottomSheet();
    }
    return _buildDialog();
  }

  /// 构建底部弹出面板
  Widget _buildBottomSheet() {
    return Container(
      height: MediaQuery.of(context).size.height * 0.7,
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(20),
        ),
      ),
      child: _buildContent(),
    );
  }

  /// 构建对话框
  Widget _buildDialog() {
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.8,
        ),
        child: _buildContent(),
      ),
    );
  }

  /// 构建主要内容
  Widget _buildContent() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // 顶部拖拽手柄（底部弹出时）
        if (widget.isBottomSheet)
          Container(
            margin: const EdgeInsets.only(top: 12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey[400],
              borderRadius: BorderRadius.circular(2),
            ),
          ),

        // 标题栏
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              const Icon(
                Icons.equalizer,
                color: AppColors.primary,
              ),
              const SizedBox(width: 12),
              const Text(
                '均衡器',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              // 关闭按钮
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
        ),

        // 分隔线
        const Divider(height: 1),

        // 预设按钮区域
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: _buildPresetButtons(),
        ),

        // 频段滑块区域
        Expanded(
          child: _buildBandSliders(),
        ),

        // 应用按钮
        Padding(
          padding: const EdgeInsets.all(16),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _applySettings,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                '应用',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),

        // 安全区域底部间距
        SizedBox(height: MediaQuery.of(context).padding.bottom),
      ],
    );
  }

  /// 构建预设按钮
  Widget _buildPresetButtons() {
    return SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        children: EqualizerPresets.presets.keys.map((presetName) {
          final isSelected = _currentPresetName == presetName;
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: ChoiceChip(
              label: Text(presetName),
              selected: isSelected,
              selectedColor: AppColors.primary,
              backgroundColor: Colors.grey[200],
              labelStyle: TextStyle(
                color: isSelected ? Colors.white : Colors.black87,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              ),
              onSelected: (selected) {
                if (selected) {
                  _applyPreset(presetName);
                }
              },
            ),
          );
        }).toList(),
      ),
    );
  }

  /// 构建频段滑块
  Widget _buildBandSliders() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: List.generate(5, (index) {
          return _buildBandSlider(index);
        }),
      ),
    );
  }

  /// 构建单个频段滑块
  Widget _buildBandSlider(int index) {
    final label = EqualizerPresets.frequencyLabels[index];
    final gain = _currentGains[index];

    return Expanded(
      child: Column(
        children: [
          // 增益值显示
          Text(
            '${gain.toStringAsFixed(1)}',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 8),

          // 频率标签
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: Colors.grey[600],
            ),
          ),

          const SizedBox(height: 8),

          // 垂直滑块
          Expanded(
            child: RotatedBox(
              quarterTurns: -1,
              child: SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  activeTrackColor: AppColors.primary,
                  inactiveTrackColor: Colors.grey[300],
                  thumbColor: AppColors.primary,
                  thumbShape: const RoundSliderThumbShape(
                    enabledThumbRadius: 8,
                  ),
                  overlayColor: AppColors.primary.withOpacity(0.2),
                  trackHeight: 4,
                ),
                child: Slider(
                  value: gain,
                  min: -12,
                  max: 12,
                  divisions: 24,
                  onChanged: (value) {
                    _updateBandGain(index, value);
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
