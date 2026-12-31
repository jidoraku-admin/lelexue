// 净水器：课本图 4-12（书页 88）是活性炭净水器——圆筒中间一层活性炭，进水口在左下、出水口在左上，水从下往上流。
// 小卵石、石英砂、活性炭、膨松棉分层的自制净水器课本没有图，只能作拓展（不进考试）。
import 'package:material_ui/material_ui.dart';

enum PurifierKind { textbook, homemade }

const Map<PurifierKind, String> kPurifierName = {
  PurifierKind.textbook: '课本图 4-12：活性炭净水器',
  PurifierKind.homemade: '自制净水器（拓展）',
};

/// 水流过的进度 [t]（0..1）→ 出水的颜色：从浑黄逐渐变清（颜色只是示意）。
Color outletColor(double t) => Color.lerp(
  const Color(0xFFB8935A),
  const Color(0xFFD8EEF8),
  t.clamp(0.0, 1.0),
)!;

String purifierNote(PurifierKind k, double t) {
  final base = switch (k) {
    PurifierKind.textbook => '水从左下进水口进入，向上流过一层活性炭，从左上出水口流出。活性炭能吸附色素和异味。',
    PurifierKind.homemade =>
      '拓展，课本没有这张图：自制净水器常把小卵石、石英砂、活性炭、膨松棉分层放，水从上往下流，一层层除去杂质。',
  };
  if (t <= 0) return '$base 拖动「水流」看水的变化。';
  if (t < 1) return '$base 水正在流过滤层，颜色渐渐变浅。';
  return '$base 出来的水变清了，但净化后的水仍可能含细菌，不能直接饮用。';
}
