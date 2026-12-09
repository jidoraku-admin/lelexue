// 首关音效与触发表（PH-101-b，Refs #5）。音效由物理对话自制（0026），
// 文件见 assets/audio/，生成脚本 tool/gen_sfx.py，触发表见 docs/ph-101-b-sfx-trigger-table.md。
// 播放器经接口注入：平台播放实现由接入层提供，此处不引入新依赖；默认不出声。

enum SfxCue {
  /// 第一次正确读数（§7.1 第 3 条）。
  firstCorrect('assets/audio/sfx_first_correct.wav'),

  /// 之后的正确读数。
  correct('assets/audio/sfx_correct.wav'),

  /// 答错：低而短、不刺耳，不惩罚。
  wrong('assets/audio/sfx_wrong.wav');

  const SfxCue(this.asset);
  final String asset;
}

abstract class SfxPlayer {
  void play(SfxCue cue);
}

class NoopSfxPlayer implements SfxPlayer {
  const NoopSfxPlayer();
  @override
  void play(SfxCue cue) {}
}

/// 触发表：由本次作答的对错与此前正确次数决定音效。
SfxCue sfxForAnswer({required bool correct, required int correctBefore}) {
  if (!correct) return SfxCue.wrong;
  return correctBefore == 0 ? SfxCue.firstCorrect : SfxCue.correct;
}
