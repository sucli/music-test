/// 主题状态管理
///
/// 负责管理应用的主题模式和强调色，
/// 通过 SharedPreferences 持久化用户的主题偏好。
library;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 主题提供者
///
/// 管理应用的深色/浅色主题切换和强调色设置，
/// 并将用户的偏好持久化到本地存储。
class ThemeProvider extends ChangeNotifier {
  static const String _keyThemeMode = 'theme_mode';
  static const String _keyAccentColor = 'accent_color';

  // ====== 状态字段 ======

  /// 主题模式（系统/亮色/暗色）
  ThemeMode _themeMode = ThemeMode.system;

  /// 强调色
  Color _accentColor = const Color(0xFF6C63FF);

  // ====== 公开状态 ======

  ThemeMode get themeMode => _themeMode;
  Color get accentColor => _accentColor;

  /// 是否为暗色模式
  bool get isDarkMode {
    switch (_themeMode) {
      case ThemeMode.dark:
        return true;
      case ThemeMode.light:
        return false;
      case ThemeMode.system:
        return WidgetsBinding.instance.platformDispatcher.platformBrightness == Brightness.dark;
    }
  }

  /// 当前主题的背景色
  Color get backgroundColor => isDarkMode ? const Color(0xFF121212) : Colors.white;

  /// 当前主题的表面色
  Color get surfaceColor => isDarkMode ? const Color(0xFF1E1E1E) : const Color(0xFFF5F5F5);

  /// 当前主题的文本颜色
  Color get textColor => isDarkMode ? Colors.white : Colors.black87;

  /// 次要文本颜色
  Color get secondaryTextColor => isDarkMode ? Colors.white54 : Colors.black54;

  /// 初始化主题，从持久化存储加载偏好
  Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // 加载主题模式
      final themeModeIndex = prefs.getInt(_keyThemeMode);
      if (themeModeIndex != null && themeModeIndex < ThemeMode.values.length) {
        _themeMode = ThemeMode.values[themeModeIndex];
      }

      // 加载强调色
      final colorValue = prefs.getInt(_keyAccentColor);
      if (colorValue != null) {
        _accentColor = Color(colorValue);
      }

      notifyListeners();
    } catch (e) {
      debugPrint('[ThemeProvider] 初始化失败: $e');
    }
  }

  /// 切换主题
  ///
  /// 按照 系统 -> 亮色 -> 暗色 -> 系统 的顺序循环切换。
  void toggleTheme() {
    switch (_themeMode) {
      case ThemeMode.system:
        _themeMode = ThemeMode.light;
        break;
      case ThemeMode.light:
        _themeMode = ThemeMode.dark;
        break;
      case ThemeMode.dark:
        _themeMode = ThemeMode.system;
        break;
    }
    _saveThemeMode();
    notifyListeners();
  }

  /// 设置主题模式
  ///
  /// [mode] 目标主题模式
  void setThemeMode(ThemeMode mode) {
    if (_themeMode == mode) return;
    _themeMode = mode;
    _saveThemeMode();
    notifyListeners();
  }

  /// 设置强调色
  ///
  /// [color] 新的强调色
  void setAccentColor(Color color) {
    if (_accentColor == color) return;
    _accentColor = color;
    _saveAccentColor();
    notifyListeners();
  }

  /// 获取主题模式的中文描述
  String get themeModeLabel {
    switch (_themeMode) {
      case ThemeMode.system:
        return '跟随系统';
      case ThemeMode.light:
        return '浅色模式';
      case ThemeMode.dark:
        return '深色模式';
    }
  }

  // ====== 内部持久化方法 ======

  void _saveThemeMode() {
    try {
      SharedPreferences.getInstance().then((prefs) {
        prefs.setInt(_keyThemeMode, _themeMode.index);
      });
    } catch (e) {
      debugPrint('[ThemeProvider] 保存主题模式失败: $e');
    }
  }

  void _saveAccentColor() {
    try {
      SharedPreferences.getInstance().then((prefs) {
        prefs.setInt(_keyAccentColor, _accentColor.value);
      });
    } catch (e) {
      debugPrint('[ThemeProvider] 保存强调色失败: $e');
    }
  }

  /// 获取 Flutter ThemeData
  ThemeData get lightTheme => ThemeData(
    brightness: Brightness.light,
    primaryColor: _accentColor,
    colorScheme: ColorScheme.light(
      primary: _accentColor,
      secondary: _accentColor,
    ),
    scaffoldBackgroundColor: Colors.white,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: Colors.black87,
      elevation: 0,
    ),
  );

  ThemeData get darkTheme => ThemeData(
    brightness: Brightness.dark,
    primaryColor: _accentColor,
    colorScheme: ColorScheme.dark(
      primary: _accentColor,
      secondary: _accentColor,
    ),
    scaffoldBackgroundColor: const Color(0xFF121212),
    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xFF121212),
      foregroundColor: Colors.white,
      elevation: 0,
    ),
  );
}
