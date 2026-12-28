// 共通（S-81-g）：字体家族兜底扫描，只依赖 dart:io 与 rendering，不依赖 flutter_test。
import 'dart:io';

import 'package:flutter/rendering.dart';

import '../widgets/lx_ui.dart';

/// 一处违规：哪段文字、实际生效的字体家族。
class LxFontViolation {
  const LxFontViolation(this.text, this.family, this.owner);
  final String text;
  final String? family;
  final String owner;
  @override
  String toString() => '「$text」字体家族=${family ?? "(未指定)"} 位于 $owner';
}

bool _needsLxFont(String s) => s.runes.any((r) => r > 0x7F);

/// 遍历渲染树里所有 RenderParagraph，解析每段 TextSpan 的有效 fontFamily（含继承），
/// 含汉字或非 ASCII 字符的文字必须用 [LxTheme.fontFamily] 或 [allowed] 中的家族。
List<LxFontViolation> collectLxFontViolations(
  RenderObject root, {
  Set<String> allowed = const <String>{},
}) {
  final out = <LxFontViolation>[];
  void visitSpan(InlineSpan span, String? inherited, String owner) {
    var family = inherited;
    if (span.style?.fontFamily != null) family = span.style!.fontFamily;
    if (span is TextSpan) {
      final t = span.text;
      if (t != null &&
          _needsLxFont(t) &&
          family != LxTheme.fontFamily &&
          !allowed.contains(family)) {
        out.add(LxFontViolation(t, family, owner));
      }
      for (final c in span.children ?? const <InlineSpan>[]) {
        visitSpan(c, family, owner);
      }
    }
  }

  void walk(RenderObject node) {
    if (node is RenderParagraph) {
      visitSpan(node.text, null, node.debugCreator?.toString() ?? '$node');
    }
    node.visitChildren(walk);
  }

  walk(root);
  return out;
}

/// 静态检查：扫描 [dirs] 下 .dart 文件，找「TextPainter( 之后 [window] 行内
/// 没有 fontFamily」的位置，返回 `路径:行号`。路径以 [baseline] 中某项结尾的文件视为已登记例外。
List<String> findTextPainterViolations(
  Iterable<Directory> dirs, {
  int window = 14,
  Set<String> baseline = const <String>{},
}) {
  final bad = <String>[];
  for (final d in dirs) {
    if (!d.existsSync()) continue;
    for (final f in d.listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      if (baseline.any(f.path.endsWith)) continue;
      final lines = f.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        if (!lines[i].contains('TextPainter' '(')) continue;
        final block = lines.skip(i).take(window).join('\n');
        if (block.contains('fontFamily')) continue;
        bad.add('${f.path}:${i + 1}');
      }
    }
  }
  return bad;
}
