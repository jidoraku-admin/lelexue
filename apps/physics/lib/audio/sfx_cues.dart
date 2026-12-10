// 首关音效触发表（PH-101-b，Refs #5；设计稿 §7.1 第 3 条；决定 0026 音效由物理自制）。
// 本文件只定义「什么时候放哪个音效」与「灯灯鼓励文案」；真正播放由 SfxPlayer 实现注入。
// 播放后端见 audio_sfx_player.dart；SilentSfxPlayer 仅作测试或静音时的空实现。
// 视觉/听觉健康：音效均 < 1 秒、音量柔和，读错用低音下行，不用尖锐音。

enum SfxCue { firstCorrect, correct, wrong, levelPass }

/// 音效文件（相对 apps/physics）。
const Map<SfxCue, String> kSfxAssets = {
  SfxCue.firstCorrect: 'assets/audio/sfx_first_correct.wav',
  SfxCue.correct: 'assets/audio/sfx_correct.wav',
  SfxCue.wrong: 'assets/audio/sfx_wrong.wav',
  SfxCue.levelPass: 'assets/audio/sfx_level_pass.wav',
};

/// 第一次正确读数时灯灯的鼓励（§7.1 第 3 条）。
const String kLampFirstCorrectText = '第一次读对了！赛道的计时器亮起来了，继续！';

/// 根据判定结果与已答对次数（含本次）决定播放哪个音效。
SfxCue sfxCueForReading({required bool correct, required int correctCount}) {
  if (!correct) return SfxCue.wrong;
  return correctCount == 1 ? SfxCue.firstCorrect : SfxCue.correct;
}

abstract class SfxPlayer {
  void play(SfxCue cue);
}

/// 默认实现：不出声（后端未接入或系统静音时使用）。
class SilentSfxPlayer implements SfxPlayer {
  const SilentSfxPlayer();
  @override
  void play(SfxCue cue) {}
}
