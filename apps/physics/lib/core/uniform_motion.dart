// 第一章 P3：根据路程-时间数据判断匀速或变速（纯 Dart，无界面依赖）。
//
// 教材依据：人教版八年级上册第一章第 3 节 p.27–p.29：
// 相同时间内路程相等为匀速直线运动，相同时间内路程不等为变速直线运动。
// 判题规则由物理学科自定，题目为原创。

/// 运动类型。
enum MotionKind { uniform, variable }

/// 浮点比较容差（m）。数据按小数给出时，避免累加误差被判为变速。
const double distanceEpsilonM = 1e-9;

/// 根据等时间间隔记录的累计路程判断运动类型。
///
/// [cumulativeDistancesM] 为每个时间点的累计路程（m），相邻时间点间隔相等，
/// 至少包含两段（三个数据点）。所有相邻间隔的路程都相等 → 匀速，否则 → 变速。
MotionKind classifyMotion(List<double> cumulativeDistancesM) {
  if (cumulativeDistancesM.length < 3) {
    throw ArgumentError.value(cumulativeDistancesM, 'cumulativeDistancesM',
        'at least 3 data points (2 intervals) are required');
  }
  final steps = <double>[
    for (var i = 1; i < cumulativeDistancesM.length; i++)
      cumulativeDistancesM[i] - cumulativeDistancesM[i - 1],
  ];
  final first = steps.first;
  final uniform = steps.every((s) => (s - first).abs() <= distanceEpsilonM);
  return uniform ? MotionKind.uniform : MotionKind.variable;
}
