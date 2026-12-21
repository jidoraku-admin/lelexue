# R5 调音台（第二章音调观测，模板 T1）

依据：`../assessment.md` R5（观测：音调 3.0）。通用约定见 [README.md](README.md)。样板：现有 `lib/ch02_pitch_observation_page.dart`（`Ch02PitchObservationPage({source, loader})`，数据 `ch02-pitch-observation.json`，逻辑 `ch02_pitch_observation.dart`）。同时作 2-2 学习屏只读版。

## 1. 玩法与动手
两个滑杆：频率、振幅。画面上正弦波随之**实时流动**（现为静态波形）：频率越高波越密，振幅越大波越高；同时发出对应短音（频率→音高，振幅→音量）。目标卡：「调成和目标音一样高」「再调得更响但音调不变」，学生调到目标区间点「对上了」。学会：音调只由频率决定，响度由振幅决定。错了提示「这是改了响度，没改音调」。

## 2. 文件结构与类名
- `lib/templates/t1_param/pitch_console_page.dart`：`class PitchConsolePage extends StatefulWidget`（构造同 r1 公共骨架）；私有 `_WavePainter extends CustomPainter`（`phase` 来自 `AnimationController`，**循环动画不累计、可暂停**）。
- 纯逻辑 `lib/templates/t1_param/t1_pitch.dart`：`bool pitchHit(double freq, double target, {double tolHz})`、`bool loudnessHit(double amp, double lo, double hi)`、`String changedWhat(double f0, double a0, double f1, double a1)`（返回 `pitch/loudness/both/none`，用于原因提示）。
- 复用现有 `lib/ch02_pitch_observation.dart` 的数据与文案解析，不改其公共签名；新数据 `pitch_console.json`：`scenes[{id, freqRange, ampRange, targetFreq, targetAmp, goal:pitch/loudness/both}]`。
- 音频：`lib/audio/audio_sfx_player.dart` 现有播放器；音高短音为 6 个音阶文件，**由私有库按 `explain-videos.md` 的音频清单合成，人听检查**，文件放 `assets/pep/g8a/audio/pitch/`，清单进数据 `audio[]`；无音频时静音退化（不报错）。

## 3. 状态管理
`_freq`、`_amp`、`_playing`、`_tier`、`_misses`；声音开关本地，默认**不自动连续发声**（点击才响，防吵）。

## 4. 共通组件与接口
`LxButton`；音频只经 `audio_sfx_player.dart`；题库 `ch02-pitch-observation.json` 的 `s2` 类题保留在「过关考验」（R10）。

## 5. 单元测试
`pitchHit` 边界；`changedWhat` 四类；数据缺键；`testWidgets`：拖频率滑杆→波形 painter 的参数变化（读状态键 `Key('pitch-freq-readout')`）→命中→`onDone`；暂停动画后 `phase` 不再前进；无音频资源时不抛异常；readOnly 无提交。

## 6. 不累七条
①5 场景可停；②一屏一台；③无计时；④同目标类型连续 ≤3；⑤连错降档（放宽容差并提示）；⑥通过先肯定；⑦声音默认关闭、可静音。

## 7. 来源与许可证
玩法类型：节奏/音游类「对准目标」（只借类型）；音频由私有库合成，纯正弦合成无版权问题；不新增依赖。
