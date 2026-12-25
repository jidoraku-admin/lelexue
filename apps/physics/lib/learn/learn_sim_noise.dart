// 学习屏只读噪声演示（PH-IN-39 R0）：选声源与减弱途径，看分贝读数与是否伤耳。不判星、不记进度。
import 'package:material_ui/material_ui.dart';

const List<(String, int)> kNoiseSources = [
  ('图书馆', 30),
  ('正常交谈', 60),
  ('街道车流', 80),
  ('电钻施工', 100),
];

/// 减弱途径：名称与大致降低的分贝数。
const List<(String, int)> kNoiseWays = [
  ('不处理', 0),
  ('防止噪声产生：关机/调小', 20),
  ('阻断噪声传播：隔音墙', 15),
  ('防止噪声进入耳朵：戴耳罩', 25),
];

int noiseLevelDb(int sourceDb, int reduceDb) =>
    (sourceDb - reduceDb).clamp(0, 140);

String noiseVerdict(int db) {
  if (db > 90) return '损伤听力';
  if (db > 70) return '影响工作学习';
  if (db > 50) return '影响休息睡眠';
  return '比较安静';
}

String noiseReadout(int sourceDb, int reduceDb) {
  final db = noiseLevelDb(sourceDb, reduceDb);
  return '耳边约 $db 分贝：${noiseVerdict(db)}';
}

class LearnNoiseSim extends StatefulWidget {
  const LearnNoiseSim({super.key, required this.hint});
  final String hint;

  @override
  State<LearnNoiseSim> createState() => _LearnNoiseSimState();
}

class _LearnNoiseSimState extends State<LearnNoiseSim> {
  int _src = 2;
  int _way = 0;

  @override
  Widget build(BuildContext context) {
    final db = noiseLevelDb(kNoiseSources[_src].$2, kNoiseWays[_way].$2);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(widget.hint),
        Wrap(
          spacing: 6,
          children: [
            for (var i = 0; i < kNoiseSources.length; i++)
              ChoiceChip(
                key: Key('noise-src-$i'),
                label: Text('${kNoiseSources[i].$1} ${kNoiseSources[i].$2} dB'),
                selected: _src == i,
                onSelected: (_) => setState(() => _src = i),
              ),
          ],
        ),
        Wrap(
          spacing: 6,
          children: [
            for (var i = 0; i < kNoiseWays.length; i++)
              ChoiceChip(
                key: Key('noise-way-$i'),
                label: Text(kNoiseWays[i].$1),
                selected: _way == i,
                onSelected: (_) => setState(() => _way = i),
              ),
          ],
        ),
        SizedBox(
          key: const Key('noise-canvas'),
          height: 24,
          width: double.infinity,
          child: LinearProgressIndicator(value: db / 120),
        ),
        Text(
          key: const Key('noise-readout'),
          noiseReadout(kNoiseSources[_src].$2, kNoiseWays[_way].$2),
        ),
      ],
    );
  }
}
