# Android 权限配置 (AndroidManifest.xml)

在 `android/app/src/main/AndroidManifest.xml` 的 `<manifest>` 标签内添加以下权限声明：

## 必需权限

### 1. 外部存储读取权限
用于读取设备上的音乐文件（Android 12 及以下）。

```xml
<uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE" />
```

### 2. 媒体音频读取权限（Android 13+）
针对 Android 13 (API 33) 及以上版本的细粒度媒体权限。

```xml
<uses-permission android:name="android.permission.READ_MEDIA_AUDIO" />
```

### 3. 前台服务权限
允许应用在后台运行前台服务（如音乐播放服务）。

```xml
<uses-permission android:name="android.permission.FOREGROUND_SERVICE" />
```

### 4. 媒体播放前台服务权限（Android 14+）
针对 Android 14 (API 34) 及以上版本，指定前台服务类型为媒体播放。

```xml
<uses-permission android:name="android.permission.FOREGROUND_SERVICE_MEDIA_PLAYBACK" />
```

### 5. 唤醒锁权限
允许应用在屏幕关闭时保持 CPU 唤醒，确保音频播放不中断。

```xml
<uses-permission android:name="android.permission.WAKE_LOCK" />
```

## 完整 AndroidManifest.xml 示例

以下是包含所有必要权限的完整 AndroidManifest.xml 配置：

```xml
<?xml version="1.0" encoding="utf-8"?>
<manifest xmlns:android="http://schemas.android.com/apk/res/android"
    xmlns:tools="http://schemas.android.com/tools"
    package="com.example.music_player">
    
    <!-- 外部存储读取权限（Android 12 及以下） -->
    <uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE" 
        android:maxSdkVersion="32" />
    
    <!-- 媒体音频读取权限（Android 13+） -->
    <uses-permission android:name="android.permission.READ_MEDIA_AUDIO" />
    
    <!-- 前台服务权限 -->
    <uses-permission android:name="android.permission.FOREGROUND_SERVICE" />
    
    <!-- 媒体播放前台服务权限（Android 14+） -->
    <uses-permission android:name="android.permission.FOREGROUND_SERVICE_MEDIA_PLAYBACK" />
    
    <!-- 唤醒锁权限 -->
    <uses-permission android:name="android.permission.WAKE_LOCK" />
    
    <application
        android:label="Music Player"
        android:name="${applicationName}"
        android:icon="@mipmap/ic_launcher"
        android:usesCleartextTraffic="true"
        tools:targetApi="31">
        
        <!-- 应用组件配置... -->
        
    </application>
</manifest>
```

## 权限说明

| 权限 | 用途 | 最低 API | 必要性 |
|------|------|----------|--------|
| READ_EXTERNAL_STORAGE | 读取外部存储音乐文件 | 16 | 必需 |
| READ_MEDIA_AUDIO | 读取媒体音频文件（细粒度） | 33 | 必需 |
| FOREGROUND_SERVICE | 运行前台服务 | 26 | 必需 |
| FOREGROUND_SERVICE_MEDIA_PLAYBACK | 媒体播放前台服务 | 34 | 必需 |
| WAKE_LOCK | 保持 CPU 唤醒 | 1 | 必需 |

## 运行时权限处理

### Android 6.0+ (API 23+) 权限请求

对于需要运行时权限请求的权限（如 READ_EXTERNAL_STORAGE），在 Dart 代码中使用 `permission_handler` 包：

```dart
import 'package:permission_handler/permission_handler.dart';

Future<void> requestStoragePermission() async {
  // 检查权限状态
  PermissionStatus status = await Permission.storage.status;
  
  if (status.isDenied) {
    // 请求权限
    status = await Permission.storage.request();
  }
  
  if (status.isPermanentlyDenied) {
    // 权限被永久拒绝，引导用户到设置页面
    openAppSettings();
  }
  
  if (status.isGranted) {
    // 权限已授予，可以读取音频文件
    // ...
  }
}
```

### Android 13+ (API 33+) 媒体权限

```dart
import 'package:permission_handler/permission_handler.dart';

Future<void> requestMediaAudioPermission() async {
  if (await Permission.audio.status.isDenied) {
    PermissionStatus status = await Permission.audio.request();
    
    if (status.isPermanentlyDenied) {
      openAppSettings();
    }
  }
}
```

## 前台服务配置

在 AndroidManifest.xml 的 `<application>` 标签内配置前台服务：

```xml
<application>
    <!-- 音乐播放服务 -->
    <service
        android:name=".service.MusicService"
        android:exported="false"
        android:foregroundServiceType="mediaPlayback" />
</application>
```

## 注意事项

1. **权限兼容性**：使用 `android:maxSdkVersion` 属性确保在高版本 Android 上使用更细粒度的权限。

2. **前台服务类型**：Android 14 (API 34) 要求明确指定前台服务类型，否则服务将无法启动。

3. **用户体验**：在请求权限前向用户说明用途，提供清晰的权限请求理由。

4. **最小化权限**：只请求应用实际需要的权限，避免过度请求权限。

5. **Google Play 审核**：确保权限声明与应用实际功能匹配，避免因权限问题被拒。

## pubspec.yaml 依赖

添加 `permission_handler` 包到 `pubspec.yaml`：

```yaml
dependencies:
  permission_handler: ^10.4.3
```

运行以下命令安装依赖：

```bash
flutter pub get
```
