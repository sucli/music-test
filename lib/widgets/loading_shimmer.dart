/// 加载骨架屏组件
///
/// 使用 shimmer 包实现的加载占位动画，用于歌曲列表等
/// 数据加载时的骨架屏效果。
library;

import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import '../utils/constants.dart';

/// 加载骨架屏
///
/// 显示一组 shimmer 动画的占位行，模拟歌曲列表的加载状态。
/// 默认显示 6 行骨架。
///
/// 示例：
/// ```dart
/// if (isLoading)
///   LoadingShimmer()
/// else
///   SongList(songs: songs)
/// ```
class LoadingShimmer extends StatelessWidget {
  /// 骨架行数
  final int rowCount;

  /// 是否显示索引号样式
  final bool showIndex;

  /// 顶部内边距
  final EdgeInsetsGeometry padding;

  const LoadingShimmer({
    super.key,
    this.rowCount = 6,
    this.showIndex = true,
    this.padding = const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseColor = isDark ? Colors.grey[800]! : Colors.grey[300]!;
    final highlightColor = isDark ? Colors.grey[700]! : Colors.grey[200]!;

    return Shimmer.fromColors(
      baseColor: baseColor,
      highlightColor: highlightColor,
      child: ListView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        padding: padding,
        itemCount: rowCount,
        itemBuilder: (context, index) => _buildShimmerRow(showIndex: showIndex),
      ),
    );
  }

  /// 构建单个骨架行
  Widget _buildShimmerRow({required bool showIndex}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          // 序号占位或封面占位
          if (showIndex)
            Container(
              width: 32,
              height: 14,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(4),
              ),
            )
          else
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(6),
              ),
            ),
          const SizedBox(width: 12),
          // 歌曲信息占位
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 标题行
                Container(
                  width: double.infinity,
                  height: 14,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(height: 8),
                // 歌手行
                Container(
                  width: 100,
                  height: 12,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          // 时长占位
          Container(
            width: 36,
            height: 12,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ],
      ),
    );
  }
}

/// 搜索结果骨架屏
///
/// 用于搜索结果页面的加载占位，不显示序号。
class SearchLoadingShimmer extends StatelessWidget {
  /// 骨架行数
  final int rowCount;

  const SearchLoadingShimmer({super.key, this.rowCount = 8});

  @override
  Widget build(BuildContext context) {
    return LoadingShimmer(
      rowCount: rowCount,
      showIndex: false,
    );
  }
}

/// 封面网格骨架屏
///
/// 用于网格布局的专辑/歌单封面加载占位。
class CoverGridShimmer extends StatelessWidget {
  /// 列数
  final int crossAxisCount;

  /// 行数
  final int rowCount;

  const CoverGridShimmer({
    super.key,
    this.crossAxisCount = 3,
    this.rowCount = 3,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseColor = isDark ? Colors.grey[800]! : Colors.grey[300]!;
    final highlightColor = isDark ? Colors.grey[700]! : Colors.grey[200]!;
    final itemCount = crossAxisCount * rowCount;

    return Shimmer.fromColors(
      baseColor: baseColor,
      highlightColor: highlightColor,
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(12),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: crossAxisCount,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 0.85,
        ),
        itemCount: itemCount,
        itemBuilder: (context, index) {
          return Column(
            children: [
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                height: 12,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 4),
              Container(
                width: 60,
                height: 10,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
