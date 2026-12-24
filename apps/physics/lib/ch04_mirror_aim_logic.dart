// 第四章「转镜子引光」玩法纯逻辑（PH-IN-82，原创）：点镜子旋转、发射光线，
// 光路按反射定律真实计算（反射角等于入射角），不计步数、不计时。

/// 一面镜子：镜面方向角（度，数学坐标，逆时针）。
class MirrorSpec {
  const MirrorSpec(this.initial, this.options);

  final int initial;

  /// 可转到的镜面角度（点一下转到下一档）。
  final List<int> options;
}

/// 光线在一面镜子上的一次反射（角度均相对法线，单位度）。
class ReflectionStep {
  const ReflectionStep({
    required this.incomingDir,
    required this.outgoingDir,
    required this.incidentAngle,
    required this.reflectedAngle,
    required this.normalDir,
  });

  final int incomingDir;
  final int outgoingDir;
  final int incidentAngle;
  final int reflectedAngle;

  /// 法线方向（朝向来光一侧）。
  final int normalDir;
}

class AimLevel {
  const AimLevel({
    required this.id,
    required this.sourceDir,
    required this.targetDir,
    required this.mirrors,
    required this.newRule,
  });

  final String id;

  /// 光源射出方向（度）。
  final int sourceDir;

  /// 目标方向：最后一次反射后的光线方向须等于它。
  final int targetDir;
  final List<MirrorSpec> mirrors;

  /// 本关新增的唯一一条规则（过关页列出）。
  final String newRule;
}

int norm360(int a) => ((a % 360) + 360) % 360;

int _diff(int a, int b) {
  final d = (a - b).abs() % 360;
  return d > 180 ? 360 - d : d;
}

/// 光线 [dir] 射到镜面角 [surface] 的镜子上；与镜面平行（擦过）返回 null。
ReflectionStep? reflectOnce(int dir, int surface) {
  final rel = ((dir - surface) % 180 + 180) % 180;
  if (rel == 0) return null;
  final out = norm360(2 * surface - dir);
  final grazing = rel > 90 ? 180 - rel : rel;
  final angle = 90 - grazing;
  final n1 = norm360(surface + 90);
  final n2 = norm360(surface - 90);
  final back = norm360(dir + 180);
  final normal = _diff(back, n1) <= _diff(back, n2) ? n1 : n2;
  return ReflectionStep(
    incomingDir: norm360(dir),
    outgoingDir: out,
    incidentAngle: angle,
    reflectedAngle: angle,
    normalDir: normal,
  );
}

/// 按各镜当前角度依次反射；中途擦过镜面则光路止于此处。
List<ReflectionStep> traceRay(AimLevel level, List<int> surfaces) {
  final steps = <ReflectionStep>[];
  var dir = level.sourceDir;
  for (final s in surfaces) {
    final st = reflectOnce(dir, s);
    if (st == null) break;
    steps.add(st);
    dir = st.outgoingDir;
  }
  return steps;
}

/// 全部镜子都反射到，且末向等于目标方向。
bool hitsTarget(AimLevel level, List<int> surfaces) {
  final steps = traceRay(level, surfaces);
  return steps.length == level.mirrors.length &&
      steps.last.outgoingDir == norm360(level.targetDir);
}

/// 点镜子：转到下一档（循环）。
int nextOption(MirrorSpec m, int current) {
  final i = m.options.indexOf(current);
  return m.options[(i + 1) % m.options.length];
}

/// 关内是否存在解。
bool isSolvable(AimLevel level) {
  bool rec(int i, List<int> cur) {
    if (i == level.mirrors.length) return hitsTarget(level, cur);
    for (final o in level.mirrors[i].options) {
      if (rec(i + 1, [...cur, o])) return true;
    }
    return false;
  }

  return rec(0, const []);
}

/// 三关：每关只加一条新规则（先转镜子，再看法线与两角，最后两面镜子接力）。
const aimLevels = [
  AimLevel(
    id: 'aim-1',
    sourceDir: 0,
    targetDir: 90,
    mirrors: [
      MirrorSpec(90, [90, 45, 135]),
    ],
    newRule: '点镜子可以转动，镜子转了，光折去的方向也跟着变',
  ),
  AimLevel(
    id: 'aim-2',
    sourceDir: 0,
    targetDir: 60,
    mirrors: [
      MirrorSpec(90, [90, 60, 30, 0]),
    ],
    newRule: '法线垂直于镜面；反射角等于入射角，看光路上标的两个角',
  ),
  AimLevel(
    id: 'aim-3',
    sourceDir: 0,
    targetDir: 180,
    mirrors: [
      MirrorSpec(135, [135, 45, 90]),
      MirrorSpec(135, [135, 45, 90]),
    ],
    newRule: '光可以连续被两面镜子反射，前一面的反射光是后一面的入射光',
  ),
];
