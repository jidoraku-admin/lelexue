// S-56-b：扫描五科 assets 数据文件，出现的字符都必须在 NotoSansSC 子集里。
// 缺字会在网页版显示空白（如化学式下标 ₂₃₄）。已知缺口登记在 _knownGaps，
// 补进字体后必须从清单里删掉（测试会提示「已补上」）。
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

/// 已知缺口：偏旁生僻字等，待完整字体（WBS S-56-b 备注）。
const Set<int> _knownGaps = <int>{
  0x4E37, 0x4E5A, 0x530A, 0x5570, 0x5ECB, // 丷 乚 匊 啰 廋
  0x62C3, 0x665E, 0x6C3E, 0x7676, 0x8002, // 拃 晞 氾 癶 耂
};

/// 需要字体子集负责的字符：音标、标点、上下标、数学符号、箭头、CJK。
bool _inScope(int r) =>
    r != 0x200D &&
    r != 0x20E3 && // emoji 连接符、键帽，随 emoji 字体
    ((r >= 0x0250 && r <= 0x036F) ||
        (r >= 0x2000 && r <= 0x23E8) ||
        (r >= 0x2190 && r <= 0x21FF) ||
        (r >= 0x3000 && r <= 0x9FFF) ||
        (r >= 0xFF00 && r <= 0xFFEF));

Set<int> _cmap(Uint8List b) {
  final d = ByteData.sublistView(b);
  final n = d.getUint16(4);
  int? off;
  for (var i = 0; i < n; i++) {
    final p = 12 + i * 16;
    if (String.fromCharCodes(b.sublist(p, p + 4)) == 'cmap') {
      off = d.getUint32(p + 8);
    }
  }
  final out = <int>{};
  final cn = d.getUint16(off! + 2);
  for (var i = 0; i < cn; i++) {
    final s = off + d.getUint32(off + 4 + i * 8 + 4);
    final f = d.getUint16(s);
    if (f == 4) {
      final sc = d.getUint16(s + 6) ~/ 2;
      final endP = s + 14;
      final startP = endP + sc * 2 + 2;
      for (var k = 0; k < sc; k++) {
        final e = d.getUint16(endP + k * 2);
        final st = d.getUint16(startP + k * 2);
        for (var c = st; c <= e && c != 0xFFFF; c++) {
          out.add(c);
        }
      }
    } else if (f == 12) {
      final g = d.getUint32(s + 12);
      for (var k = 0; k < g; k++) {
        final st = d.getUint32(s + 16 + k * 12);
        final e = d.getUint32(s + 20 + k * 12);
        for (var c = st; c <= e; c++) {
          out.add(c);
        }
      }
    }
  }
  return out;
}

void main() {
  const fonts = [
    'assets/fonts/NotoSansSC-Regular-subset.ttf',
    'assets/fonts/NotoSansSC-Bold-subset.ttf',
  ];

  test('化学式下标、上标在两个字重里都有字形', () {
    for (final f in fonts) {
      final cm = _cmap(File(f).readAsBytesSync());
      final need = [
        ...List.generate(10, (i) => 0x2080 + i),
        0x2070, 0x00B9, 0x00B2, 0x00B3, // ⁰ ¹ ² ³
        0x2074, 0x2075, 0x2076, 0x2077, 0x2078, 0x2079, 0x207A, 0x207B,
      ];
      final miss = need.where((c) => !cm.contains(c)).toList();
      expect(miss, isEmpty,
          reason:
              '$f 缺 ${miss.map((c) => 'U+${c.toRadixString(16)}').join(' ')}');
    }
  });

  test('五科 assets 数据里的字符都在字体子集内', () {
    final cm = _cmap(File(fonts[0]).readAsBytesSync());
    final cmBold = _cmap(File(fonts[1]).readAsBytesSync());
    final root = Directory('../../apps');
    final seen = <int, String>{};
    for (final e in root.listSync(recursive: true)) {
      if (e is! File) continue;
      final p = e.path;
      // 构建产物（apps/*/build、.dart_tool）不是源数据，自托管运行器上可能残留旧产物。
      if (p.contains('/build/') || p.contains('/.dart_tool/')) continue;
      if (!p.contains('/assets/') ||
          !(p.endsWith('.json') || p.endsWith('.tsv'))) {
        continue;
      }
      String text;
      try {
        text = utf8.decode(e.readAsBytesSync());
      } catch (_) {
        continue;
      }
      for (final r in text.runes) {
        if (!_inScope(r)) continue; // 拉丁字母、彩色 emoji 交给系统后备字体
        if (cm.contains(r) && cmBold.contains(r)) continue;
        seen.putIfAbsent(r, () => p);
      }
    }
    final missing = seen.keys.where((c) => !_knownGaps.contains(c)).toList()
      ..sort();
    final fixed = _knownGaps.where((c) => !seen.containsKey(c)).toList();
    expect(fixed, isEmpty, reason: '已补上，请从 _knownGaps 删掉：$fixed');
    expect(
      missing,
      isEmpty,
      reason:
          '字体子集缺字：\n${missing.map((c) => 'U+${c.toRadixString(16).toUpperCase()} ${String.fromCharCode(c)} ← ${seen[c]}').join('\n')}',
    );
  });
}
