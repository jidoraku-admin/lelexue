/// 发音失败的统一出口：不再静默。
///
/// 背景：英语慢读、故事配音等因资源没打包，Web 上播放遇 404 不抛错，页面什么也不说，
/// 学生只觉得「没声音」，测试也抓不到。现在各处发音失败（索引里没有这条音频、播放抛错、
/// 点了之后迟迟没开始播放）都走 [report]：写一行 `[audio-fail]` 日志，记进 [failures]
/// （测试可以断言它为空），并在入口挂了 [messengerKey] 时给学生一句简短提示。
library audio_failure;

import 'package:flutter/foundation.dart'
    show ValueListenable, ValueNotifier, debugPrint;
import 'package:material_ui/material_ui.dart';

class AudioFailureReporter {
  const AudioFailureReporter._();

  /// 入口（hub 或各科独立运行的 MaterialApp）把它设为 `scaffoldMessengerKey`，提示才能显示；
  /// 没挂时只写日志。
  static final GlobalKey<ScaffoldMessengerState> messengerKey =
      GlobalKey<ScaffoldMessengerState>();

  static final List<String> _failures = <String>[];

  /// 本次运行里报告过的失败（测试读它）。
  static List<String> get failures => List.unmodifiable(_failures);

  /// 失败总数变化通知（测试或调试面板可监听）。
  static final ValueNotifier<int> count = ValueNotifier<int>(0);
  static ValueListenable<int> get listenable => count;

  static const String hint = '声音没放出来，再点一下试试';

  /// 报告一次发音失败。[what] 写清是哪条（如「慢读 Hello! / Hi!」），[error] 是底层异常或原因。
  static void report(String what, [Object? error]) {
    final line = '[audio-fail] $what${error == null ? '' : '：$error'}';
    _failures.add(line);
    count.value = _failures.length;
    debugPrint(line);
    final m = messengerKey.currentState;
    if (m == null) return;
    m
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(
        content: Text(hint),
        duration: Duration(seconds: 2),
      ));
  }

  /// 仅测试用：清空记录。
  static void resetForTest() {
    _failures.clear();
    count.value = 0;
  }
}
