// S-56-b、S-81-c：扫描五科 assets 数据文件与各应用、共通 lib 的 Dart 界面字符串，出现的字符都必须在 NotoSansSC 子集里。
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
  // 英语 Unit5 考试题新增音标 ə ʊ（#8866），待 S-56-b 重跑 add_fallback_glyphs.py 补入后删除
  0x259, 0x28A,
};

/// 默认彩色 emoji 呈现（Emoji_Presentation=Yes），由系统 emoji 字体渲染，不走 Symbols2 回退。
/// 文字呈现的符号（如 ⛰ U+26F0、▾ U+25BE）不在此列，必须在子集里。
const Set<int> _colorEmoji = <int>{
  0x23E9, 0x23EA, 0x23EB, 0x23EC, 0x23F0, 0x23F3, // ⏩⏪⏫⏬⏰⏳
  0x25FD, 0x25FE, 0x2614, 0x2615, // ◽◾☔☕
  0x2648, 0x2649, 0x264A, 0x264B, 0x264C, 0x264D, // 星座
  0x264E, 0x264F, 0x2650, 0x2651, 0x2652, 0x2653,
  0x267F, 0x2693, 0x26A1, 0x26AA, 0x26AB, 0x26BD, 0x26BE, // ♿⚓⚡⚪⚫⚽⚾
  0x26C4, 0x26C5, 0x26CE, 0x26D4, 0x26EA, 0x26F2, 0x26F3, // ⛄⛅⛎⛔⛪⛲⛳
  0x26F5, 0x26FA, 0x26FD, 0x2705, 0x270A, 0x270B, 0x2728, // ⛵⛺⛽✅✊✋✨
  0x274C, 0x274E, 0x2753, 0x2754, 0x2755, 0x2757, // ❌❎❓❔❕❗
  0x2795, 0x2796, 0x2797, 0x27B0, 0x27BF, 0x2B1B, 0x2B1C, 0x2B50, 0x2B55,
};

/// 需要字体子集负责的字符：音标、标点、上下标、数学符号、箭头、CJK。
bool _inScope(int r) =>
    !_colorEmoji.contains(r) &&
    r != 0x200D &&
    r != 0x20E3 && // emoji 连接符、键帽，随 emoji 字体
    ((r >= 0x0250 && r <= 0x036F) ||
        (r >= 0x2000 && r <= 0x2BFF) ||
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

/// 文本里需要字体子集负责、但两个字重里缺字形的字符。
Iterable<int> _outOfFont(String text, Set<int> cm, Set<int> cmBold) =>
    text.runes
        .where((r) => _inScope(r) && !(cm.contains(r) && cmBold.contains(r)));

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
      expect(
        miss,
        isEmpty,
        reason: '$f 缺 ${miss.map((c) => 'U+${c.toRadixString(16)}').join(' ')}',
      );
    }
  });

  test('五科 assets 数据与界面源码字符串里的字符都在字体子集内', () {
    final cm = _cmap(File(fonts[0]).readAsBytesSync());
    final cmBold = _cmap(File(fonts[1]).readAsBytesSync());
    final seen = <int, String>{};
    final entries = [
      ...Directory('../../apps').listSync(recursive: true),
      ...Directory('lib').listSync(recursive: true),
    ];
    for (final e in entries) {
      if (e is! File) continue;
      final p = e.path;
      // 构建产物（apps/*/build、.dart_tool）不是源数据，自托管运行器上可能残留旧产物。
      if (p.contains('/build/') || p.contains('/.dart_tool/')) continue;
      final isData =
          p.contains('/assets/') && (p.endsWith('.json') || p.endsWith('.tsv'));
      // 界面字符串：各应用与共通 lib 下的 Dart 源码（去掉注释，注释不会上屏）。
      final isUi = p.endsWith('.dart') &&
          (p.startsWith('lib/') || p.contains('/lib/')) &&
          !p.contains('/test/');
      if (!isData && !isUi) continue;
      String text;
      try {
        text = utf8.decode(e.readAsBytesSync());
      } catch (_) {
        continue;
      }
      if (isUi) {
        text = text
            .split('\n')
            .where(
              (l) => !l.trimLeft().startsWith('//') && !l.contains('RegExp('),
            )
            .map((l) => l.replaceFirst(RegExp(r'\s//\s.*\$'), ''))
            .join('\n');
      }
      // 拉丁字母、彩色 emoji 交给系统后备字体（_inScope 已排除）。
      for (final r in _outOfFont(text, cm, cmBold)) {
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

  test('自检：检查器能拦住符号区漏字符（U+26F0 山形符号）', () {
    final cm = _cmap(File(fonts[0]).readAsBytesSync());
    final cmBold = _cmap(File(fonts[1]).readAsBytesSync());
    final miss = _outOfFont(
      "Text('\u26F0 山 H\u2082O \u{1F600}')",
      cm,
      cmBold,
    ).toSet();
    expect(
      miss,
      contains(0x26F0),
      reason: '符号区漏字符必须被报出，实际：$miss',
    );
    expect(miss.contains(0x2082), isFalse, reason: '下标 2 在子集内，不应误报');
    expect(miss.contains(0x1F600), isFalse, reason: '彩色 emoji 不归字体子集管');
  });
}
