/// 跟读识别的平台通道引擎（S-70-a）。
///
/// Android、iOS 的本机离线识别由各端原生代码实现，经 MethodChannel
/// [ReadAlongChannelEngine.channelName] 与本类对接，约定见
/// docs/architecture/shared/read-along-channel.md。
/// 原生端必须只用设备离线识别（Android 离线语言包、iOS requiresOnDeviceRecognition）；
/// 原生端回答 onDevice=false 或通道不存在时，[ReadAlongChannelEngine.create] 返回 null，
/// 调用方保留听读对比，绝不回退云端。Web 端不走本通道（浏览器识别会上云），直接返回 null。
library read_along_channel;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';

import 'read_along.dart';

class ReadAlongChannelEngine implements ReadAlongEngine {
  ReadAlongChannelEngine._(this._channel, this.runsOnDevice);

  static const String channelName = 'lelexue/read_along';

  final MethodChannel _channel;

  @override
  final bool runsOnDevice;

  /// 探测本平台是否有「在设备上识别」的原生实现；没有则返回 null。
  /// [forceWeb] 仅供测试模拟 Web。
  static Future<ReadAlongChannelEngine?> create({
    MethodChannel channel = const MethodChannel(channelName),
    bool? forceWeb,
  }) async {
    if (forceWeb ?? kIsWeb) return null;
    try {
      final onDevice = await channel.invokeMethod<bool>('isOnDevice');
      if (onDevice != true) return null;
      return ReadAlongChannelEngine._(channel, true);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  @override
  Future<bool> isOfflineReady() async {
    try {
      return (await _channel.invokeMethod<bool>('isOfflineReady')) ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Future<String> listenOnce({required Duration timeout}) async {
    try {
      final text = await _channel.invokeMethod<String>(
        'listenOnce',
        {'timeoutMs': timeout.inMilliseconds},
      );
      return text ?? '';
    } on PlatformException {
      return '';
    } on MissingPluginException {
      return '';
    }
  }
}
