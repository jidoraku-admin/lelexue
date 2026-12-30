// S-81-r（Refs #8148）：界面与数据里不许出现打包字体（NotoSansSC 子集）没有的字符，
// 尤其是彩色表情（🔊 ❤ 等）：浏览器找不到字形会去 fonts.gstatic.com 下字体，
// 国内加载慢或显示方块。做法沿用 no_google_dependency_test.dart：扫 apps/*/lib 的
// Dart 字符串（去注释）与 apps/*/assets 的文本数据，报出 文件:行号。
// 存量登记在 [_pendingFix]（文件相对仓库根 → 缺字字符集合），各科改成图标或换字后必须删除条目
// （条目已无缺字时本测试反而失败，防止清单只增不减）。
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

/// 存量：文件相对仓库根 → 允许出现的缺字（字符码点）。由各科线程改图标后删除。
const Map<String, Set<int>> _pendingFix = {
  'apps/chemistry/assets/rj/g9a/data/chemistry_triple_match.json': {
    0x20E3,
    0x23E9,
    0x26BD,
    0x26FD,
    0x2705,
    0x2728,
    0x2753,
    0x2795,
    0x2796,
    0xFE0F,
    0x1F30B,
    0x1F321,
    0x1F327,
    0x1F32B,
    0x1F32C,
    0x1F332,
    0x1F333,
    0x1F33D,
    0x1F33E,
    0x1F33F,
    0x1F34C,
    0x1F34E,
    0x1F36C,
    0x1F373,
    0x1F376,
    0x1F386,
    0x1F388,
    0x1F3D7,
    0x1F3ED,
    0x1F440,
    0x1F443,
    0x1F48E,
    0x1F4A1,
    0x1F4A7,
    0x1F4A8,
    0x1F4BB,
    0x1F4C9,
    0x1F4CA,
    0x1F4CF,
    0x1F4D6,
    0x1F4DD,
    0x1F500,
    0x1F504,
    0x1F50B,
    0x1F522,
    0x1F525,
    0x1F529,
    0x1F52C,
    0x1F534,
    0x1F535,
    0x1F53B,
    0x1F56F,
    0x1F58B,
    0x1F637,
    0x1F68C,
    0x1F692,
    0x1F697,
    0x1F6AB,
    0x1F6B0,
    0x1F6B2,
    0x1F6D6,
    0x1F6E2,
    0x1F7E0,
    0x1F7E3,
    0x1F7E5,
    0x1F7EB,
    0x1F944,
    0x1F95B,
    0x1F962,
    0x1F964,
    0x1F96B,
    0x1F9B7,
    0x1F9C2,
    0x1F9CA,
    0x1F9E2,
    0x1F9EA,
    0x1F9EE,
    0x1F9F2,
    0x1F9F4,
    0x1F9F7,
    0x1F9FB,
    0x1FA94,
    0x1FA99,
    0x1FAA2,
    0x1FAA7,
    0x1FAA8,
    0x1FAC1,
    0x1FAD9,
    0x1FAE7,
  },
  'apps/chinese/assets/tongbian/g3a/chinese-learn-unit2.json': {
    0x2E88,
  },
  'apps/chinese/assets/tongbian/g3a/chinese-learn-unit7.json': {
    0x2EAE,
  },
  'apps/math/assets/pep/g3a/data/math-g3-unit03-build-items.json': {
    0xFE0F,
    0x1F4CE,
    0x1F9F0,
    0x1F9FD,
  },
  'apps/physics/assets/pep/g8a/data/ch01_p4_frame_drag.json': {
    0x200D,
    0x26F5,
    0xFE0F,
    0x1F333,
    0x1F3DF,
    0x1F4A1,
    0x1F5FB,
    0x1F5FC,
    0x1F683,
    0x1F686,
    0x1F697,
    0x1F699,
    0x1F69A,
    0x1F6E9,
    0x1F6F6,
    0x1F9CD,
    0x1F9D1,
    0x1FAB5,
  },
  'apps/physics/lib/pitch_studio/pitch_studio_page.dart': {
    0x1F604,
    0x1F61F,
    0x1F62E,
    0x1F642,
  },
};

/// 子集里没有、但已登记为生僻字缺口的字符（与 glyph_coverage_test 的 _knownGaps 一致）。
const Set<int> _knownGaps = <int>{
  0x9FFF, // 代码里的 CJK 区间上界
  0x4E37, 0x4E5A, 0x530A, 0x5570, 0x5ECB,
  0x62C3, 0x665E, 0x6C3E, 0x7676, 0x8002,
};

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

/// 需要由打包字体负责的范围：音标、U+2000 以上的符号/CJK/全角，以及补充平面（彩色表情）。
bool _inScope(int r) => (r >= 0x0250 && r <= 0x036F) || r >= 0x2000;

/// 返回 text 中打包字体缺字的 (行号, 码点)。
List<(int, int)> findMissing(String text, Set<int> cm, Set<int> cmBold) {
  final out = <(int, int)>[];
  final lines = text.split('\n');
  for (var i = 0; i < lines.length; i++) {
    for (final r in lines[i].runes) {
      if (_inScope(r) &&
          !_knownGaps.contains(r) &&
          !(cm.contains(r) && cmBold.contains(r))) {
        out.add((i + 1, r));
      }
    }
  }
  return out;
}

String _hex(int r) => 'U+${r.toRadixString(16).toUpperCase()}';

String _stripComments(String src) => src
    .split('\n')
    .map((l) => l.trimLeft().startsWith('//')
        ? ''
        : l.replaceFirst(RegExp(r'\s//\s.*$'), ''))
    .join('\n');

Directory _repoRoot() {
  var d = Directory.current.absolute;
  for (var i = 0; i < 6; i++) {
    if (Directory('${d.path}/apps').existsSync() &&
        Directory('${d.path}/packages/shared').existsSync()) {
      return d;
    }
    d = d.parent;
  }
  throw StateError('找不到仓库根目录');
}

void main() {
  final cm = _cmap(
      File('assets/fonts/NotoSansSC-Regular-subset.ttf').readAsBytesSync());
  final cmBold =
      _cmap(File('assets/fonts/NotoSansSC-Bold-subset.ttf').readAsBytesSync());

  test('自检：故意放入彩色表情或缺字字符时会被报出（含行号）', () {
    final hit = findMissing("a\nText('🔊 听')\nText('🔊')", cm, cmBold);
    expect(hit.map((e) => e.$1).toSet(), {2, 3});
    expect(hit.map((e) => e.$2), contains(0x1F50A));
    expect(findMissing("Text('H₂O 山 →')", cm, cmBold), isEmpty);
  });

  test('各科 lib 字符串与 assets 文本数据里没有打包字体缺的字符（存量见清单）', () {
    final root = _repoRoot();
    final bad = <String>[];
    final seen = <String>{};
    for (final e in Directory('${root.path}/apps').listSync(recursive: true)) {
      if (e is! File) continue;
      final rel = e.path.substring(root.path.length + 1);
      if (rel.contains('/build/') || rel.contains('/.dart_tool/')) continue;
      final isData = RegExp(r'^apps/[^/]+/assets/').hasMatch(rel) &&
          RegExp(r'\.(json|tsv|csv|txt|md)$').hasMatch(rel);
      final isUi = RegExp(r'^apps/[^/]+/lib/.*\.dart$').hasMatch(rel);
      if (!isData && !isUi) continue;
      String text;
      try {
        text = utf8.decode(e.readAsBytesSync());
      } catch (_) {
        continue;
      }
      if (isUi) text = _stripComments(text);
      final hits = findMissing(text, cm, cmBold);
      final allowed = _pendingFix[rel] ?? const <int>{};
      final extra = hits.where((h) => !allowed.contains(h.$2)).toList();
      if (hits.isNotEmpty && allowed.isNotEmpty) seen.add(rel);
      for (final h in extra) {
        bad.add('$rel:${h.$1} ${_hex(h.$2)} ${String.fromCharCode(h.$2)}');
      }
    }
    final stale = [
      for (final k in _pendingFix.keys)
        if (!seen.contains(k)) '$k：已无缺字或文件不存在，请从 _pendingFix 删除'
    ];
    expect(bad, isEmpty, reason: '打包字体没有这些字符（改成图标或换字）：\n${bad.join('\n')}');
    expect(stale, isEmpty);
  });
}
