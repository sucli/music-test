# iOS 权限配置 (Info.plist)

在 `ios/Runner/Info.plist` 中添加以下键值对：

## 必需权限

### 1. 麦克风权限
用于音频会话配置和后台播放支持。

```xml
<key>NSMicrophoneUsageDescription</key>
<string>此应用需要访问麦克风以支持音频播放和后台播放功能。</string>
```

### 2. 后台音频模式
允许应用在后台继续播放音频。

```xml
<key>UIBackgroundModes</key>
<array>
    <string>audio</string>
</array>
```

### 3. 设备能力要求
声明应用所需的设备硬件能力。

```xml
<key>UIRequiredDeviceCapabilities</key>
<array>
    <string>armv7</string>
</array>
```

## 完整 Info.plist 示例

以下是包含所有必要权限的完整 Info.plist 配置：

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <!-- 其他已有配置... -->
    
    <!-- 麦克风权限 -->
    <key>NSMicrophoneUsageDescription</key>
    <string>此应用需要访问麦克风以支持音频播放和后台播放功能。</string>
    
    <!-- 后台音频模式 -->
    <key>UIBackgroundModes</key>
    <array>
        <string>audio</string>
    </array>
    
    <!-- 设备能力要求 -->
    <key>UIRequiredDeviceCapabilities</key>
    <array>
        <string>armv7</string>
    </array>
</dict>
</plist>
```

## 权限说明

| 权限 | 用途 | 必要性 |
|------|------|--------|
| NSMicrophoneUsageDescription | 音频会话配置和后台播放支持 | 必需 |
| UIBackgroundModes (audio) | 允许应用在后台播放音频 | 必需 |
| UIRequiredDeviceCapabilities | 声明设备硬件要求 | 建议 |

## 注意事项

1. **隐私权限**：iOS 要求在首次访问麦克风时向用户请求权限，必须提供 `NSMicrophoneUsageDescription` 字段说明用途。

2. **后台播放**：配置 `UIBackgroundModes` 中的 `audio` 后，应用可以在后台继续播放音频，但需要正确配置音频会话。

3. **App Store 审核**：确保权限描述准确反映应用的实际用途，避免因权限描述不当被拒。

4. **最低系统版本**：建议设置 `MinimumOSVersion` 为 iOS 12.0 或更高版本以获得最佳兼容性。
