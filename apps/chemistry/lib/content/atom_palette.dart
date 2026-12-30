// 化学全科统一的原子画法：同一种原子到处同色、大小按真实原子半径的比例。
// 画分子、微观示意、原子模型时一律从这里取，不在各页自己写颜色（C-IN-341）。
import 'dart:ui' show Color;

/// 原子颜色（元素符号 → 颜色）。H 近白（画时要描边），C 深灰，O 红，N 蓝，Cl 绿，Na 紫。
const Map<String, Color> kAtomColor = {
  'H': Color(0xFFF3F6FA),
  'C': Color(0xFF4A4F57),
  'N': Color(0xFF4C7BE0),
  'O': Color(0xFFE5534B),
  'Na': Color(0xFF9B5DE5),
  'Mg': Color(0xFF1FA6A6),
  'Al': Color(0xFFB9A58F),
  'Si': Color(0xFFB08D57),
  'P': Color(0xFFFF9F1C),
  'S': Color(0xFFF2C94C),
  'Cl': Color(0xFF3FB950),
  'K': Color(0xFFC77DFF),
  'Ca': Color(0xFF6FB3D6),
  'Fe': Color(0xFFE07B39),
  'Cu': Color(0xFFB87333),
  'Zn': Color(0xFF7D8FA5),
};

/// 原子半径（pm，计算值），用来按比例画大小：H 最小，Na 最大。
const Map<String, double> kAtomRadiusPm = {
  'H': 53,
  'C': 67,
  'N': 56,
  'O': 48,
  'Na': 190,
  'Mg': 145,
  'Al': 118,
  'Si': 111,
  'P': 98,
  'S': 88,
  'Cl': 79,
  'K': 243,
  'Ca': 194,
  'Fe': 156,
  'Cu': 145,
  'Zn': 142,
};

/// 取颜色；没登记的元素用中性灰（并由测试保证课里用到的元素都已登记）。
Color atomColorOf(String sym) => kAtomColor[sym] ?? const Color(0xFF90A4AE);

/// 取半径（pm）。
double atomRadiusOf(String sym) => kAtomRadiusPm[sym] ?? 100;

/// 原子内部粒子的颜色：质子红、中子灰、电子蓝（原子构成示意图统一用）。
const Color kProtonColor = Color(0xFFE5534B);
const Color kNeutronColor = Color(0xFFA9B2BD);
const Color kElectronColor = Color(0xFF2F7DD1);
