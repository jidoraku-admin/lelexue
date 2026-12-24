# 跟读识别平台通道约定（S-70-a）

Dart 侧：`packages/shared/lib/read_along/read_along_channel.dart`。通道名 `lelexue/read_along`。

| 方法 | 参数 | 返回 | 要求 |
|---|---|---|---|
| `isOnDevice` | 无 | bool | 仅当识别确实在设备上完成时回 true；会上云则回 false |
| `isOfflineReady` | 无 | bool | 离线语言包就绪才回 true |
| `listenOnce` | `timeoutMs` int | String | 听一次返回识别文本；音频只在内存，不落盘不上传；失败回空串 |

- Android：只用设备离线识别（确认离线包可用）；iOS：`requiresOnDeviceRecognition = true`。
- Web：不使用本通道。浏览器自带识别（Web Speech API）会上云，不得使用；有本机 WASM 模型后另行注册 `ReadAlongEngine`，在此之前 Web 不启用评分。
- 原生实现放各 App 的平台目录（`apps/<科目>/android|ios`），属各端接入工作，本包不含原生代码；麦克风权限与说明文案随接入补充。
- 上线前须法务复核录音与未成年人语音条款。
