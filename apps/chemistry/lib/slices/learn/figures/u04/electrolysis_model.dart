// 电解水装置的数据：通电时间 → 两根玻璃管里收集到的气体体积，以及检验结果。
// 课本图 4-17（书页 92）是带刻度的电解器：两根玻璃管、铁架台、直流电源。
// 负极管里是氢气，正极管里是氧气，体积比约 2∶1（课本实验现象，页码待核）。

/// 单根管能收集的最大体积（刻度格数，示意）。
const int kTubeCapacity = 10;

/// 通电进度 [t]（0..1）→ 负极管氢气体积（格）。
/// 最多收集到 8 格，水面始终在电极以上（电极在管底部）。
double hydrogenVolume(double t) => (t.clamp(0.0, 1.0)) * 8;

/// 正极管氧气体积是氢气的一半。
double oxygenVolume(double t) => hydrogenVolume(t) / 2;

enum ElectrolysisTest { none, negative, positive }

const List<String> kElectrolysisTestLabels = ['不检验', '检验负极管的气体', '检验正极管的气体'];

String electrolysisNote(double t, ElectrolysisTest test) {
  if (t <= 0) return '接通直流电源前，两根管里都装满水。拖动「通电时间」开始电解。';
  final h = hydrogenVolume(t);
  final o = oxygenVolume(t);
  final base =
      '负极管收集到约 ${h.toStringAsFixed(1)} 格气体，'
      '正极管约 ${o.toStringAsFixed(1)} 格：体积比约 2∶1。';
  switch (test) {
    case ElectrolysisTest.none:
      return '$base 点下面的按钮，分别检验两管里的气体。';
    case ElectrolysisTest.negative:
      return '把燃着的木条靠近负极管口：气体能燃烧，火焰淡蓝色，是氢气。';
    case ElectrolysisTest.positive:
      return '把带火星的木条伸进正极管：木条复燃，是氧气。';
  }
}
