# 跟读识别平台通道约定（S-70-a）

Dart 侧：`packages/shared/lib/read_along/read_along_channel.dart`。通道名 `lelexue/read_along`。

| 方法 | 参数 | 返回 | 要求 |
|---|---|---|---|
| `isOnDevice` | 无 | bool | 仅当识别确实在设备上完成时回 true；会上云则回 false |
| `isOfflineReady` | 无 | bool | 离线语言包就绪才回 true |
| `listenOnce` | `timeoutMs` int | String | 听一次返回识别文本；音频只在内存，不落盘不上传；失败回空串 |

- Android：只用设备离线识别（确认离线包可用）；iOS：`requiresOnDeviceRecognition = true`。
- Web：不使用本通道。浏览器自带识别（Web Speech API）会上云，不得使用；有本机 WASM 模型后另行注册 `ReadAlongEngine`，在此之前 Web 不启用评分。
- 决定（S-70-a 收尾）：本期 Web 端不启用跟读评分，保留听读对比。原因：本机 WASM 识别模型需引入数十 MB 二进制与许可核查，云端槽无法构建与实测；`createReadAlongService(localEngine:)` 已留注册口，装入后无需改调用方。后续若引入，另开泳道。
- 原生实现已作为 Flutter 插件放在 `packages/shared/android`（Java，ReadAlongPlugin，仅 Android 13+ 的 createOnDeviceSpeechRecognizer，更低版本 isOnDevice=false）与 `packages/shared/ios`（Swift，requiresOnDeviceRecognition），依赖 shared 的 App 自动注册，无需改各科平台目录。
- 各 App 需自行在 Info.plist 补 NSMicrophoneUsageDescription、NSSpeechRecognitionUsageDescription（文案须经法务复核）；Android 的 RECORD_AUDIO 由插件 manifest 合并。
- 本轮原生代码未在云端槽做原生构建与真机验证，待有 Android/iOS 构建环境时实测。
- 上线前须法务复核录音与未成年人语音条款。
