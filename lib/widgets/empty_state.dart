/// 空状态组件
///
/// 用于展示空数据状态的占位组件，包含图标、提示文本和可选的操作按钮。
/// 适用于搜索无结果、歌单为空、播放历史为空等场景。
library;

import 'package:flutter/material.dart';

import '../utils/constants.dart';

/// 空状态组件
///
/// 居中显示图标、文本和可选操作按钮的占位界面。
/// 适用于各种列表为空或搜索无结果的场景。
///
/// 示例：
/// ```dart
/// EmptyState(
///   icon: Icons.search_off,
///   text: '没有找到相关歌曲',
///   actionText: '换个关键词试试',
///   onAction: () => clearSearch(),
/// )
/// ```
class EmptyState extends StatelessWidget {
  /// 图标
  final IconData icon;

  /// 提示文本
  final String text;

  /// 操作按钮文本（可选，不传则不显示按钮）
  final String? actionText;

  /// 操作按钮点击回调
  final VoidCallback? onAction;

  /// 图标大小
  final double iconSize;

  /// 图标颜色
  final Color? iconColor;

  /// 整体内边距
  final EdgeInsetsGeometry padding;

  const EmptyState({
    super.key,
    required this.icon,
    required this.text,
    this.actionText,
    this.onAction,
    this.iconSize = 72,
    this.iconColor,
    this.padding = const EdgeInsets.all(32),
  });

  /// 搜索无结果的空状态
  const EmptyState.search({super.key})
      : icon = Icons.search_off_rounded,
        text = '没有找到相关歌曲',
        actionText = null,
        onAction = null,
        iconSize = 72,
        iconColor = null,
        padding = const EdgeInsets.all(32);

  /// 歌单为空的空状态
  const EmptyState.playlist({super.key})
      : icon = Icons.queue_music,
        text = '还没有歌曲，快去搜索吧',
        actionText = null,
        onAction = null,
        iconSize = 72,
        iconColor = null,
        padding = const EdgeInsets.all(32);

  /// 播放历史为空的空状态
  const EmptyState.history({super.key})
      : icon = Icons.history,
        text = '暂无播放记录',
        actionText = null,
        onAction = null,
        iconSize = 72,
        iconColor = null,
        padding = const EdgeInsets.all(32);

  /// 网络错误的空状态
  const EmptyState.network({super.key})
      : icon = Icons.wifi_off_rounded,
        text = '网络连接失败，请检查网络设置',
        actionText = '重试',
        onAction = null,
        iconSize = 72,
        iconColor = null,
        padding = const EdgeInsets.all(32);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: padding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 图标
            Icon(
              icon,
              size: iconSize,
              color: iconColor ?? AppColors.placeholder,
            ),
            const SizedBox(height: 16),
            // 提示文本
            Text(
              text,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                color: AppColors.textSecondaryLight,
                height: 1.5,
              ),
            ),
            // 操作按钮
            if (actionText != null && onAction != null) ...[
              const SizedBox(height: 20),
              OutlinedButton(
                onPressed: onAction,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.primary),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 10,
                  ),
                ),
                child: Text(actionText!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
