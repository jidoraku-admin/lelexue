import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// CH-03-f：第 1–3 章配图按 S-41-c / asset-production-pipeline 第 4、5 节核对。
// 同时核对第 2、3 章配音（assets/voice）；第 1 章配音未入库，仍待补。
void main() {
  final artDir = Directory('assets/art');
  final svgs = artDir
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.svg'))
      .toList();
  String rel(File f) => f.path.substring('assets/art/'.length);

  test('静图共 30 张，命名为小写英文、数字、连字符', () {
    expect(svgs.length, 30);
    final name = RegExp(r'^[a-z0-9-]+\.svg$');
    for (final f in svgs) {
      expect(name.hasMatch(f.uri.pathSegments.last), isTrue, reason: rel(f));
    }
  });

  test('单张不超过 150 KB', () {
    for (final f in svgs) {
      expect(f.lengthSync(), lessThanOrEqualTo(150 * 1024), reason: rel(f));
    }
  });

  test('SVG 不含文字、位图、脚本、外链与动画元素；分镜图 1280×720', () {
    final bad = RegExp(r'<text|<image|<script|<animate|<set |<foreignObject');
    final extHref = RegExp(r'href="(?!#)');
    for (final f in svgs) {
      final s = f.readAsStringSync();
      expect(bad.hasMatch(s), isFalse, reason: rel(f));
      expect(extHref.hasMatch(s), isFalse, reason: '${rel(f)} 含外链');
      if (rel(f).startsWith('story/')) {
        expect(s.contains('viewBox="0 0 1280 720"'), isTrue, reason: rel(f));
      }
    }
  });

  test('每张静图在 SOURCES.md 有记录，且无多余记录（0048）', () {
    final src = File('assets/art/SOURCES.md').readAsStringSync();
    final listed =
        RegExp(r'^\| (\S+\.svg) \| (CN-U1-A-\d{3}) \|', multiLine: true)
            .allMatches(src)
            .map((m) => m.group(1)!)
            .toList();
    expect(listed.toSet().length, listed.length, reason: '记录重复');
    expect(listed.toSet(), svgs.map(rel).toSet());
    expect(src.contains('`ai`'), isTrue);
  });

  test('需求 id 覆盖 CN-U1-A-001…030', () {
    final src = File('assets/art/SOURCES.md').readAsStringSync();
    final ids = RegExp(r'CN-U1-A-(\d{3})')
        .allMatches(src)
        .map((m) => int.parse(m.group(1)!))
        .toSet();
    expect(ids, List<int>.generate(30, (i) => i + 1).toSet());
  });

  test('pubspec 已登记 assets/art/ 各目录', () {
    final p = File('pubspec.yaml').readAsStringSync();
    for (final d in [
      'assets/art/',
      'assets/art/story/ch1/',
      'assets/art/story/ch2/',
      'assets/art/story/ch3/',
    ]) {
      expect(p.contains('- $d'), isTrue, reason: d);
    }
  });

  // 配音位于 assets/voice/chN/；第 1 章配音尚未入库（CH-03-e1 需求单标「未交付」）。
  for (final ch in [2, 3]) {
    test('第 $ch 章配音 8 条，与 SOURCES.md 一一对应且已登记 pubspec', () {
      final dir = Directory('assets/voice/ch$ch');
      final mp3 = dir
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.mp3'))
          .toList();
      expect(mp3.length, 8);
      final src = File('${dir.path}/SOURCES.md').readAsStringSync();
      final listed = RegExp(r'^\| (ch\d-\d{2}) \| \S+ \| ([\d.]+) \| (\d+) \|',
              multiLine: true)
          .allMatches(src)
          .toList();
      expect(listed.map((m) => m.group(1)).toSet(),
          {for (var i = 1; i <= 8; i++) 'ch$ch-0$i'});
      for (final m in listed) {
        final f = File('${dir.path}/${m.group(1)}.mp3');
        expect(f.existsSync(), isTrue, reason: f.path);
        expect(f.lengthSync(), int.parse(m.group(3)!), reason: f.path);
        expect(double.parse(m.group(2)!), inInclusiveRange(0.5, 10));
      }
      expect(File('pubspec.yaml').readAsStringSync(),
          contains('- assets/voice/ch$ch/'));
    });
  }
}
