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
  // ↔↕⬆⬇ 已由 add_fallback_glyphs.py 补入；⏩ 与键帽 ⃣ DejaVu 也没有，需各科改用图标。
  0x23E9, 0x20E3,
  // U+9FFF 是语文 word_chain_rule.dart 里的 CJK 区间上界，仅比较用，不显示（S-56-c）。
  0x9FFF,
  // S-81-c：收紧检查后新暴露的文本呈现符号，网页版会回退 Noto Sans Symbols2（请求
  // fonts.gstatic.com）。英语 ✗ ❤（frog_pond 等）、语文 ✕、数学 ✗ ✦ ✧ ✏ ❔、
  // 物理 ✈、化学 triple_match 数据 ☀☁☠♨♻⚖⚛⛏⛰✂✌✍❄。
  // 补法：tool/add_fallback_glyphs.py 的 CODEPOINTS 已列入，需有 fonttools 的机器
  // 重新运行后从这里删除；或各科改用字体已有的字符（× ♥ 等，属各科范围）。
  0x2600, 0x2601, 0x2620, 0x2668, 0x267B, 0x2696, 0x269B, 0x26CF, 0x26F0,
  0x2702, 0x2708, 0x270C, 0x270D, 0x270F, 0x2715, 0x2717, 0x2726, 0x2727,
  0x2744, 0x2754, 0x2764,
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
// S-81-c：只豁免默认就按 emoji 呈现的字符；★ ✓ ✗ ❤ ☁ 等文本呈现的符号会触发
// Noto Sans Symbols2 回退（网页版请求 fonts.gstatic.com），必须在自带字体里。
const _emojiPresentation = <int>{
  0x2705, 0x2728, 0x2753, 0x2795, 0x2796, 0x26A1, 0x26AA, 0x26AB,
  0x26BD, 0x26F5, 0x26FD, 0x200D, 0xFE0F,
};
bool _emojiLike(int c) => c >= 0x1F000 || _emojiPresentation.contains(c);

void main() {
  test('五科数据与界面字符串用到的字符都在中文字体子集里（S-56-b/c，除已知缺口）', () {
    final inShared = Directory.current.path.endsWith('packages/shared');
    final root = inShared ? Directory('../../apps') : Directory('apps');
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
    final files = <FileSystemEntity>[
      ...root.listSync(recursive: true, followLinks: false),
      ...Directory(inShared ? 'lib' : 'packages/shared/lib')
          .listSync(recursive: true, followLinks: false),
    ];
    for (final e in files) {
      if (e is! File) continue;
      final p = e.path;
      final isData = p.contains('/assets/') &&
          (p.endsWith('.json') || p.endsWith('.csv') || p.endsWith('.txt'));
      // S-56-c：界面字符串（各科 lib 下的 .dart）也要在自带字体里。
      final isUi = p.contains('/lib/') && p.endsWith('.dart');
      if (!isData && !isUi) continue;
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
