import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

/// S-56-b：扫描五科 assets 的 json/csv/txt，出现的字符必须在共通中文字体子集里。
/// 已知缺口（基线）在 [_knownGaps]；新增缺口或基线字符已补上，都会让测试失败。
/// 补字体的办法见 packages/shared/assets/fonts/README.md。
const _knownGaps = <int>{
  // 音标与上下标已由 tool/add_fallback_glyphs.py 补入（S-56-b）。
  // 偏旁与生僻字（DejaVu 没有，需 Noto Sans SC 完整字体）
  0x2E88, 0x2EAE, 0x4E37, 0x4E5A, 0x530A, 0x5570, 0x5ECB,
  0x62C3, 0x665E, 0x6C3E, 0x7676, 0x8002,
  // 箭头与键帽类符号（⬆⬇⏩ ⃣ ↔↕），来自化学三合一等新数据，主线已有，非本 PR 引入；
  // 需补字形或由各科改用图标，登记于 S-56-b 跟进。
  0x2B06, 0x2B07, 0x23E9, 0x20E3, 0x2194, 0x2195,
};

Set<int> _cmap(Uint8List d) {
  final b = ByteData.sublistView(d);
  final n = b.getUint16(4);
  var off = -1;
  for (var i = 0; i < n; i++) {
    final p = 12 + 16 * i;
    if (String.fromCharCodes(d.sublist(p, p + 4)) == 'cmap') {
      off = b.getUint32(p + 8);
    }
  }
  expect(off, greaterThan(0), reason: '字体里找不到 cmap');
  final cs = <int>{};
  final nt = b.getUint16(off + 2);
  for (var i = 0; i < nt; i++) {
    final o = off + b.getUint32(off + 4 + 8 * i + 4);
    final f = b.getUint16(o);
    if (f == 4) {
      final sc = b.getUint16(o + 6) ~/ 2;
      for (var k = 0; k < sc; k++) {
        final end = b.getUint16(o + 14 + 2 * k);
        final start = b.getUint16(o + 16 + 2 * sc + 2 * k);
        for (var c = start; c <= end; c++) {
          cs.add(c);
        }
      }
    } else if (f == 12) {
      final g = b.getUint32(o + 12);
      for (var k = 0; k < g; k++) {
        final s = b.getUint32(o + 16 + 12 * k);
        final e = b.getUint32(o + 20 + 12 * k);
        for (var c = s; c <= e; c++) {
          cs.add(c);
        }
      }
    }
  }
  return cs;
}

// 由彩色 emoji 字体负责的符号，不要求在中文字体里。
bool _emojiLike(int c) =>
    c >= 0x1F000 || (c >= 0x2600 && c <= 0x27BF) || c == 0x200D || c == 0xFE0F;

void main() {
  test('五科数据用到的字符都在中文字体子集里（S-56-b，除已知缺口）', () {
    final root = Directory.current.path.endsWith('packages/shared')
        ? Directory('../../apps')
        : Directory('apps');
    expect(root.existsSync(), isTrue);
    final fonts = [
      'NotoSansSC-Regular-subset.ttf',
      'NotoSansSC-Bold-subset.ttf',
    ];
    final covered = <int>{};
    for (final f in fonts) {
      final bytes = File('assets/fonts/$f').readAsBytesSync();
      final cs = _cmap(bytes);
      covered.addAll(covered.isEmpty ? cs : cs.intersection(covered));
    }
    final used = <int, String>{};
    for (final e in root.listSync(recursive: true, followLinks: false)) {
      if (e is! File) continue;
      final p = e.path;
      if (!p.contains('/assets/')) continue;
      if (!(p.endsWith('.json') || p.endsWith('.csv') || p.endsWith('.txt'))) {
        continue;
      }
      final text = utf8.decode(e.readAsBytesSync(), allowMalformed: true);
      for (final r in text.runes) {
        if (r > 0x7F && !_emojiLike(r)) used.putIfAbsent(r, () => p);
      }
    }
    final missing = used.keys.where((c) => !covered.contains(c)).toSet();
    final fresh = missing.difference(_knownGaps);
    final fixed = _knownGaps.difference(missing);
    String show(Iterable<int> s) => s
        .map((c) => 'U+${c.toRadixString(16).toUpperCase()} '
            '${String.fromCharCode(c)} (${used[c] ?? "-"})')
        .join('\n');
    expect(fresh, isEmpty, reason: '数据里出现字体子集没有的字符，需补字体：\n${show(fresh)}');
    expect(fixed, isEmpty,
        reason: '这些已知缺口已补上，请从 _knownGaps 删除：\n${show(fixed)}');
  });
}
