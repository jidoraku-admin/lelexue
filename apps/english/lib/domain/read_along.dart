/// 语音跟读录音回放与自检（WBS 16.4，英语-94）。
///
/// 依据：R-2（MVP 只做逐词跟读、录音回放与自检，不评分）；未成年人数据最小化：
/// 录音只保存在本机，不上传，自检后即丢弃。本文件只含纯逻辑，录音与播放由外部注入。
library;

/// 麦克风权限状态。
enum MicPermission { unknown, granted, denied }

/// 自检结果：学生自己听完回放后的选择，不计分、不上传。
enum SelfCheck { soundsOk, tryAgain }

/// 单个单词的跟读阶段。
enum ReadAlongStage { listenModel, recording, playback, selfCheck, done }

/// 录音器接口，由平台实现注入。
abstract class Recorder {
  Future<MicPermission> requestPermission();
  Future<void> start();

  /// 停止并返回录音的本地路径。
  Future<String> stop();
  Future<void> play(String path);
  Future<void> discard(String path);
}

/// 逐词跟读会话。没有任何分数字段（R-2）。
class ReadAlongSession {
  ReadAlongSession({required this.words, required this.recorder});

  final List<String> words;
  final Recorder recorder;

  int _index = 0;
  ReadAlongStage _stage = ReadAlongStage.listenModel;
  String? _path;
  MicPermission permission = MicPermission.unknown;
  final Map<String, SelfCheck> _checks = {};
  final Set<String> _retried = {};

  int get index => _index;
  ReadAlongStage get stage => _stage;
  bool get finished => _stage == ReadAlongStage.done;
  String? get currentWord => finished || words.isEmpty ? null : words[_index];

  /// 一次就自检通过（没点过「再试一次」）的词数，结算页星级用。
  int get firstTryOk => words
      .where((w) => _checks.containsKey(w) && !_retried.contains(w))
      .length;
  Map<String, SelfCheck> get checks => Map.unmodifiable(_checks);

  /// 示范音听完后开始录音；权限被拒时留在示范阶段，返回 false，不影响其他学习。
  Future<bool> startRecording() async {
    if (_stage != ReadAlongStage.listenModel || words.isEmpty) return false;
    if (permission != MicPermission.granted) {
      permission = await recorder.requestPermission();
      if (permission != MicPermission.granted) return false;
    }
    await recorder.start();
    _stage = ReadAlongStage.recording;
    return true;
  }

  Future<void> stopRecording() async {
    if (_stage != ReadAlongStage.recording) return;
    _path = await recorder.stop();
    _stage = ReadAlongStage.playback;
  }

  /// 回放自己的录音，播放后进入自检。
  Future<void> playBack() async {
    final p = _path;
    if (_stage != ReadAlongStage.playback &&
        _stage != ReadAlongStage.selfCheck) {
      return;
    }
    if (p == null) return;
    await recorder.play(p);
    _stage = ReadAlongStage.selfCheck;
  }

  /// 自检：选「再试一次」回到示范阶段重录，选「听起来可以」进入下一词。
  Future<void> submitSelfCheck(SelfCheck result) async {
    if (_stage != ReadAlongStage.selfCheck) return;
    final p = _path;
    if (p != null) await recorder.discard(p);
    _path = null;
    if (result == SelfCheck.tryAgain) {
      _retried.add(words[_index]);
      _stage = ReadAlongStage.listenModel;
      return;
    }
    _checks[words[_index]] = result;
    if (_index + 1 >= words.length) {
      _stage = ReadAlongStage.done;
    } else {
      _index++;
      _stage = ReadAlongStage.listenModel;
    }
  }

  /// 中途退出：丢弃未处理的录音。
  Future<void> abort() async {
    final p = _path;
    if (p != null) await recorder.discard(p);
    _path = null;
  }
}
