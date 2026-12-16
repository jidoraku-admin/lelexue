import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:audioplayers/audioplayers.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import '../domain/read_along.dart';

/// 真实录音器（EN-T-255，对标 A6）：用设备麦克风录音，文件只放在本机临时目录，
/// 仅供本机回放自检，自检后由 [discard] 删除；不评分、不上传、不存服务端（0051）。
/// 录音涉及未成年人个人信息，上线前须法务复核（硬性规则 3）。
class DeviceRecorder implements Recorder {
  DeviceRecorder({AudioRecorder? recorder, AudioPlayer? player})
    : _recInjected = recorder,
      _playerInjected = player;

  // 懒创建：没真正录音前不触碰平台插件，测试与不支持的平台不受影响。
  final AudioRecorder? _recInjected;
  final AudioPlayer? _playerInjected;
  AudioRecorder? _recLazy;
  AudioPlayer? _playerLazy;
  AudioRecorder get _rec => _recInjected ?? (_recLazy ??= AudioRecorder());
  AudioPlayer get _player => _playerInjected ?? (_playerLazy ??= AudioPlayer());

  @override
  Future<MicPermission> requestPermission() async {
    if (kIsWeb) return MicPermission.denied; // 网页端首版不录音
    try {
      return await _rec.hasPermission()
          ? MicPermission.granted
          : MicPermission.denied;
    } catch (_) {
      return MicPermission.denied;
    }
  }

  @override
  Future<void> start() async {
    final dir = await getTemporaryDirectory();
    final path =
        '${dir.path}/read_along_${DateTime.now().microsecondsSinceEpoch}.m4a';
    await _rec.start(const RecordConfig(), path: path);
  }

  @override
  Future<String> stop() async => await _rec.stop() ?? '';

  @override
  Future<void> play(String path) async {
    if (path.isEmpty) return;
    await _player.play(DeviceFileSource(path));
  }

  @override
  Future<void> discard(String path) async {
    await _player.stop();
    if (path.isEmpty) return;
    final f = File(path);
    if (await f.exists()) await f.delete();
  }

  Future<void> dispose() async {
    await _recLazy?.dispose();
    await _playerLazy?.dispose();
  }
}
