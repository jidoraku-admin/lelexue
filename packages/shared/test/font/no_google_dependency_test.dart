// S-76-f（Refs #4255）：全仓库禁止依赖 Google 地址。
// ① 每个 TextPainter 的文字样式必须指定随包字体（大陆连不上 Google 字体时，
//    未指定字体的画布文字会整片不显示，见 PR #6954）；
// ② 任何 pubspec / lib 不得引入 google_fonts 或 fonts.googleapis.com 等地址。
// 他科目录里尚未修的旧写法登记在 [_pendingFix]，由各科修掉后必须从清单删除
// （清单里的文件已合规时本测试反而失败，防止清单只增不减）。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// 尚未修的旧写法（他科负责范围）：文件相对仓库根 → 允许的违规数。
const Map<String, int> _pendingFix = {
  'apps/chemistry/lib/slices/f01_build/formula_build_run_page.dart': 1,
  'apps/chemistry/lib/slices/recipe/recipe_gas_bench.dart': 1,
  'apps/chemistry/lib/slices/recipe/recipe_bench.dart': 3,
  'apps/chemistry/lib/slices/recipe/recipe_co2_bench.dart': 1,
  'apps/chemistry/lib/slices/recipe/recipe_water_bench.dart': 1,
  'apps/chemistry/lib/slices/recipe/recipe_burn_bench.dart': 1,
  'apps/chemistry/lib/slices/phenomenon/phenomenon_bench.dart': 1,
  'apps/chemistry/lib/slices/experiment/spot_figures.dart': 1,
  'apps/english/lib/ui/match_clear_page.dart': 1,
};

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

List<File> _files(Directory root, String ext) {
  final out = <File>[];
  for (final top in ['apps', 'packages']) {
    final dir = Directory('${root.path}/$top');
    if (!dir.existsSync()) continue;
    for (final e in dir.listSync(recursive: true, followLinks: false)) {
      if (e is! File || !e.path.endsWith(ext)) continue;
      final rel = e.path.substring(root.path.length + 1);
      if (rel.contains('/.dart_tool/') || rel.contains('/build/')) continue;
      if (ext == '.dart' &&
          !RegExp(r'^(apps|packages)/[^/]+/lib/').hasMatch(rel)) {
        continue;
      }
      out.add(e);
    }
  }
  return out;
}

String _rel(Directory root, File f) => f.path.substring(root.path.length + 1);

/// 取 `TextPainter(` 起始处配平括号的整段文本。
String _block(String src, int start) {
  var depth = 0;
  for (var i = src.indexOf('(', start); i < src.length; i++) {
    final c = src[i];
    if (c == '(') depth++;
    if (c == ')') {
      depth--;
      if (depth == 0) return src.substring(start, i + 1);
    }
  }
  return src.substring(start);
}

/// 返回未指定随包字体的 TextPainter 数量。
int countUnstyledPainters(String src) {
  var n = 0;
  for (final m in RegExp(r'\bTextPainter\(').allMatches(src)) {
    final b = _block(src, m.start);
    final styled = b.contains('fontFamily') ||
        b.contains('LxTheme.') ||
        b.contains('textStyle') ||
        b.contains('copyWith');
    if (!styled) n++;
  }
  return n;
}

void main() {
  test('扫描器自检：识别未指定字体的 TextPainter', () {
    expect(
      countUnstyledPainters(
          "TextPainter(text: TextSpan(text: 'a', style: TextStyle(fontSize: 9)), textDirection: TextDirection.ltr)"),
      1,
    );
    expect(
      countUnstyledPainters(
          "TextPainter(text: TextSpan(text: 'a', style: TextStyle(fontFamily: LxTheme.fontFamily)), textDirection: TextDirection.ltr)"),
      0,
    );
  });

  test('全部 lib 的 TextPainter 都指定随包字体（旧写法见清单）', () {
    final root = _repoRoot();
    final bad = <String>[];
    final stale = <String>[];
    final seen = <String>{};
    for (final f in _files(root, '.dart')) {
      final rel = _rel(root, f);
      final n = countUnstyledPainters(f.readAsStringSync());
      final allowed = _pendingFix[rel] ?? 0;
      if (allowed > 0) seen.add(rel);
      if (n > allowed) bad.add('$rel：$n 处未指定 fontFamily（允许 $allowed）');
      if (n < allowed) stale.add('$rel：已降到 $n 处，请改清单');
    }
    for (final k in _pendingFix.keys) {
      if (!seen.contains(k)) stale.add('$k：文件不存在或已合规，请从清单删除');
    }
    expect(bad, isEmpty,
        reason: 'TextPainter 的 TextStyle 必须加 fontFamily: LxTheme.fontFamily');
    expect(stale, isEmpty, reason: '已修好的文件请从 _pendingFix 删除');
  });

  test('不得引入 google_fonts 或 Google 字体/CDN 地址', () {
    final root = _repoRoot();
    final bad = <String>[];
    final re = RegExp(
        r'google_fonts|fonts\.googleapis\.com|fonts\.gstatic\.com|www\.gstatic\.com|googleusercontent\.com');
    for (final f in [..._files(root, '.dart'), ..._files(root, 'pubspec.yaml')]) {
      final lines = f.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        final t = lines[i].trimLeft();
        if (t.startsWith('//') || t.startsWith('#')) continue;
        if (re.hasMatch(lines[i])) bad.add('${_rel(root, f)}:${i + 1}');
      }
    }
    expect(bad, isEmpty);
  });
}
