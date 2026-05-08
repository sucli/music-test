/// 权限管理助手
///
/// 提供应用所需的权限配置文档和运行时权限请求工具方法。
/// 包含 Android 和 iOS 平台特定的权限处理逻辑。
library;

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

/// 权限配置信息
///
/// 列出应用所需的各项权限及其用途说明。
class PermissionConfig {
  PermissionConfig._();

  /// Android 平台所需权限
  static const Map<String, String> androidPermissions = {
    'android.permission.READ_EXTERNAL_STORAGE': '读取设备外部存储中的音乐文件',
    'android.permission.READ_MEDIA_AUDIO': '读取媒体音频文件（Android 13+ 细粒度权限）',
    'android.permission.FOREGROUND_SERVICE': '运行前台音乐播放服务',
    'android.permission.FOREGROUND_SERVICE_MEDIA_PLAYBACK': '运行媒体播放前台服务（Android 14+）',
    'android.permission.WAKE_LOCK': '保持 CPU 唤醒，确保音频播放不中断',
  };

  /// iOS 平台所需权限配置键
  static const Map<String, String> iosPermissions = {
    'NSMicrophoneUsageDescription': '访问麦克风以支持音频播放和后台播放功能',
    'UIBackgroundModes (audio)': '允许应用在后台继续播放音频',
    'UIRequiredDeviceCapabilities': '声明应用所需的设备硬件能力',
  };

  /// 获取当前平台的权限列表
  static Map<String, String> get currentPlatformPermissions {
    if (Platform.isAndroid) {
      return androidPermissions;
    } else if (Platform.isIOS) {
      return iosPermissions;
    }
    return {};
  }
}

/// 权限管理工具类
///
/// 提供运行时权限请求和检查的工具方法。
class PermissionsHelper {
  /// 请求存储权限（Android 12 及以下）
  ///
  /// 返回 true 表示权限已授予，false 表示被拒绝。
  static Future<bool> requestStoragePermission() async {
    if (!Platform.isAndroid) return true;

    try {
      PermissionStatus status = await Permission.storage.status;

      if (status.isGranted) {
        return true;
      }

      if (status.isDenied) {
        status = await Permission.storage.request();
      }

      if (status.isPermanentlyDenied) {
        debugPrint('[PermissionsHelper] 存储权限被永久拒绝，引导用户到设置页面');
        await openAppSettings();
        return false;
      }

      return status.isGranted;
    } catch (e) {
      debugPrint('[PermissionsHelper] 请求存储权限失败: $e');
      return false;
    }
  }

  /// 请求媒体音频权限（Android 13+）
  ///
  /// 针对 Android 13 (API 33) 及以上版本的细粒度媒体权限。
  /// 返回 true 表示权限已授予，false 表示被拒绝。
  static Future<bool> requestMediaAudioPermission() async {
    if (!Platform.isAndroid) return true;

    try {
      // 检查 Android 版本，只有 Android 13+ 需要此权限
      PermissionStatus status = await Permission.audio.status;

      if (status.isGranted) {
        return true;
      }

      if (status.isDenied) {
        status = await Permission.audio.request();
      }

      if (status.isPermanentlyDenied) {
        debugPrint('[PermissionsHelper] 媒体音频权限被永久拒绝，引导用户到设置页面');
        await openAppSettings();
        return false;
      }

      return status.isGranted;
    } catch (e) {
      debugPrint('[PermissionsHelper] 请求媒体音频权限失败: $e');
      return false;
    }
  }

  /// 请求麦克风权限（iOS 和部分 Android 场景）
  ///
  /// 返回 true 表示权限已授予，false 表示被拒绝。
  static Future<bool> requestMicrophonePermission() async {
    try {
      PermissionStatus status = await Permission.microphone.status;

      if (status.isGranted) {
        return true;
      }

      if (status.isDenied) {
        status = await Permission.microphone.request();
      }

      if (status.isPermanentlyDenied) {
        debugPrint('[PermissionsHelper] 麦克风权限被永久拒绝，引导用户到设置页面');
        await openAppSettings();
        return false;
      }

      return status.isGranted;
    } catch (e) {
      debugPrint('[PermissionsHelper] 请求麦克风权限失败: $e');
      return false;
    }
  }

  /// 检查并请求所有必需的权限
  ///
  /// 按顺序请求所有应用所需的权限。
  /// 返回 true 表示所有关键权限已授予。
  static Future<bool> requestAllPermissions() async {
    bool allGranted = true;

    if (Platform.isAndroid) {
      // Android 13+ 使用细粒度权限，旧版本使用存储权限
      final hasAudioPermission = await requestMediaAudioPermission();
      if (!hasAudioPermission) {
        // 回退到传统存储权限
        final hasStoragePermission = await requestStoragePermission();
        if (!hasStoragePermission) {
          allGranted = false;
        }
      }
    }

    // iOS 和部分 Android 场景需要麦克风权限
    final hasMicPermission = await requestMicrophonePermission();
    if (!hasMicPermission) {
      allGranted = false;
    }

    return allGranted;
  }

  /// 检查特定权限是否已授予
  ///
  /// [permission] 要检查的权限类型
  /// 返回 true 表示权限已授予。
  static Future<bool> checkPermission(Permission permission) async {
    try {
      final status = await permission.status;
      return status.isGranted;
    } catch (e) {
      debugPrint('[PermissionsHelper] 检查权限失败: $e');
      return false;
    }
  }

  /// 打开应用设置页面
  ///
  /// 当权限被永久拒绝时，引导用户手动到设置页面开启权限。
  static Future<void> openSettings() async {
    try {
      await openAppSettings();
    } catch (e) {
      debugPrint('[PermissionsHelper] 打开设置页面失败: $e');
    }
  }

  /// 获取权限状态描述
  ///
  /// [permission] 权限类型
  /// 返回权限状态的中文描述。
  static Future<String> getPermissionStatusDescription(Permission permission) async {
    try {
      final status = await permission.status;
      switch (status) {
        case PermissionStatus.granted:
          return '已授予';
        case PermissionStatus.denied:
          return '已拒绝';
        case PermissionStatus.permanentlyDenied:
          return '永久拒绝（需手动开启）';
        case PermissionStatus.restricted:
          return '受限制（系统策略）';
        case PermissionStatus.provisional:
          return '临时授权';
        default:
          return '未知状态';
      }
    } catch (e) {
      debugPrint('[PermissionsHelper] 获取权限状态失败: $e');
      return '未知';
    }
  }
}

/// 平台特定的权限处理说明
///
/// 提供不同平台的权限配置最佳实践和注意事项。
class PlatformPermissionNotes {
  PlatformPermissionNotes._();

  /// Android 权限处理说明
  static const String androidNotes = '''
Android 权限处理注意事项：

1. 运行时权限（Android 6.0+）
   - 存储权限需要在运行时请求
   - 建议使用 permission_handler 包简化权限请求流程

2. 前台服务（Android 8.0+）
   - 后台服务需要升级为前台服务
   - 必须显示持续通知
   - Android 14+ 需要指定 foregroundServiceType

3. 细粒度媒体权限（Android 13+）
   - READ_EXTERNAL_STORAGE 已弃用
   - 使用 READ_MEDIA_AUDIO 替代
   - 提供更精细的媒体文件访问控制

4. 唤醒锁
   - 确保在音频播放期间保持 CPU 唤醒
   - 播放停止后释放唤醒锁

5. 电池优化
   - 将应用加入电池优化白名单
   - 使用 foreground service 避免被系统杀死
''';

  /// iOS 权限处理说明
  static const String iosNotes = '''
iOS 权限处理注意事项：

1. Info.plist 配置
   - 必须在 Info.plist 中声明权限用途
   - 权限描述必须准确反映实际用途
   - 否则会被 App Store 审核拒绝

2. 后台音频播放
   - 配置 UIBackgroundModes 中的 audio
   - 正确配置 AVAudioSession
   - 处理音频中断事件（来电、其他音频播放）

3. 麦克风权限
   - 首次访问时系统会自动弹出权限请求
   - 提供清晰的权限用途说明
   - 被拒绝后需要手动到设置页面开启

4. App Store 审核
   - 确保权限声明与应用功能匹配
   - 提供详细的隐私政策说明
   - 避免请求不必要的权限

5. 后台运行限制
   - iOS 对后台运行有严格限制
   - 使用 Background Audio 模式而非其他后台模式
   - 处理应用被系统挂起的情况
''';

  /// 获取当前平台的权限说明
  static String get currentPlatformNotes {
    if (Platform.isAndroid) {
      return androidNotes;
    } else if (Platform.isIOS) {
      return iosNotes;
    }
    return '当前平台的权限处理说明暂未提供。';
  }
}
