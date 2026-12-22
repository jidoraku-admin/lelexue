// T1 测速场纯逻辑（无界面依赖）。PH-IN-39，依 round2/briefs/r3-speed-track.md。原创内容。

/// 赛道上的一个计时点：路程 s（m）与到达时间 t（s），累计值。
class Checkpoint {
  const Checkpoint(this.s, this.t);
  final double s;
  final double t;
}

/// 离 [pos]（m）最近的计时点下标。
int nearestCheckpoint(List<Checkpoint> cps, double pos) {
  var best = 0;
  for (var i = 1; i < cps.length; i++) {
    if ((cps[i].s - pos).abs() < (cps[best].s - pos).abs()) best = i;
  }
  return best;
}

/// 从起点到第 [i] 个计时点的平均速度（m/s）；i 为 0（起点）时抛 ArgumentError。
double averageSpeedTo(List<Checkpoint> cps, int i) {
  if (i <= 0 || i >= cps.length) {
    throw ArgumentError('终点旗须在起点之后');
  }
  return cps[i].s / cps[i].t;
}

/// 计时点是否合法：从 (0,0) 起，s、t 严格递增，至少 3 个点。
bool checkpointsValid(List<Checkpoint> cps) {
  if (cps.length < 3 || cps.first.s != 0 || cps.first.t != 0) return false;
  for (var i = 1; i < cps.length; i++) {
    if (cps[i].s <= cps[i - 1].s || cps[i].t <= cps[i - 1].t) return false;
  }
  return true;
}
