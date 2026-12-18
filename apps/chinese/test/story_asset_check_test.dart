import 'volume_paths.dart';

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// CH-03-f：第 1–3 章配图按 S-41-c / asset-production-pipeline 第 4、5 节核对。
// 配音音频尚未入库（CH-03-e2/e3 标注「配音音频待补」），本测试只核对已有静图，
// 并在 audio 目录出现后要求每个音频有同名文本稿。
void main() {
  // 通用角色图在 assets/art/；分镜图随册放在 assets/tongbian/g3a/art/story/（CH-69-c），
  // SOURCES.md 仍以 story/chN/… 记录，按相对路径对齐。
  const storyRoot = '$testVolumeDir/art/';
  final svgs =
      [
            ...Directory('assets/art').listSync(recursive: true),
            ...Directory(storyRoot).listSync(recursive: true),
          ]
          .whereType<File>()
          .where((f) => f.path.endsWith('.svg'))
          // 视觉 v2 单元缩略图与学科兜底图（CH-71）另由 unit_thumb_test 核对，不属于剧情静图。
          .where(
            (f) =>
                !f.path.contains('/art/unit/') &&
                !f.path.endsWith('/subject-chinese.svg'),
          )
          .toList();
  String rel(File f) => f.path.startsWith(storyRoot)
      ? f.path.substring(storyRoot.length)
      : f.path.substring('assets/art/'.length);

  test('静图共 72 张，命名为小写英文、数字、连字符', () {
    expect(svgs.length, 72);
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
    final listed = RegExp(
      r'^\| (\S+\.svg) \| (CN-U[12345678]-A-\d{3}) \|',
      multiLine: true,
    ).allMatches(src).map((m) => m.group(1)!).toList();
    expect(listed.toSet().length, listed.length, reason: '记录重复');
    expect(listed.toSet(), svgs.map(rel).toSet());
    expect(src.contains('`ai`'), isTrue);
  });

  test('需求 id 覆盖 CN-U1-A-001…030 、CN-U2-A-001…006 、CN-U3-A-001…006 、CN-U4-A-001…006 、CN-U5-A-001…006 、CN-U6-A-001…006 与 CN-U7-A-001…006', () {
    final src = File('assets/art/SOURCES.md').readAsStringSync();
    final ids = RegExp(r'CN-U1-A-(\d{3})')
        .allMatches(src)
        .map((m) => int.parse(m.group(1)!))
        .toSet();
    expect(ids, List<int>.generate(30, (i) => i + 1).toSet());
    final ids2 = RegExp(r'CN-U2-A-(\d{3})')
        .allMatches(src)
        .map((m) => int.parse(m.group(1)!))
        .toSet();
    expect(ids2, List<int>.generate(6, (i) => i + 1).toSet());
    final ids3 = RegExp(r'CN-U3-A-(\d{3})')
        .allMatches(src)
        .map((m) => int.parse(m.group(1)!))
        .toSet();
    expect(ids3, List<int>.generate(6, (i) => i + 1).toSet());
    final ids4 = RegExp(r'CN-U4-A-(\d{3})')
        .allMatches(src)
        .map((m) => int.parse(m.group(1)!))
        .toSet();
    expect(ids4, List<int>.generate(6, (i) => i + 1).toSet());
    final ids5 = RegExp(r'CN-U5-A-(\d{3})')
        .allMatches(src)
        .map((m) => int.parse(m.group(1)!))
        .toSet();
    expect(ids5, List<int>.generate(6, (i) => i + 1).toSet());
    final ids6 = RegExp(r'CN-U6-A-(\d{3})')
        .allMatches(src)
        .map((m) => int.parse(m.group(1)!))
        .toSet();
    expect(ids6, List<int>.generate(6, (i) => i + 1).toSet());
    final ids7 = RegExp(r'CN-U7-A-(\d{3})')
        .allMatches(src)
        .map((m) => int.parse(m.group(1)!))
        .toSet();
    expect(ids7, List<int>.generate(6, (i) => i + 1).toSet());
    final ids8 = RegExp(r'CN-U8-A-(\d{3})')
        .allMatches(src)
        .map((m) => int.parse(m.group(1)!))
        .toSet();
    expect(ids8, List<int>.generate(6, (i) => i + 1).toSet());
  });

  test('pubspec 已登记 assets/art/ 各目录', () {
    final p = File('pubspec.yaml').readAsStringSync();
    for (final d in [
      'assets/art/',
      '$testVolumeDir/art/story/ch1/',
      '$testVolumeDir/art/story/ch2/',
      '$testVolumeDir/art/story/ch3/',
      '$testVolumeDir/art/story/ch4/',
      '$testVolumeDir/art/story/ch5/',
      '$testVolumeDir/art/story/ch6/',
      '$testVolumeDir/art/story/ch7/',
      '$testVolumeDir/art/story/ch8/',
      '$testVolumeDir/art/story/ch9/',
      '$testVolumeDir/art/story/ch10/',
    ]) {
      expect(p.contains('- $d'), isTrue, reason: d);
    }
  });

  // 配音入库在 assets/tongbian/g3a/voice/chN/（CH-03-e2/e3 实际路径），每章 SOURCES.md 登记。
  // 第 1 章配音（CN-U1-V-001…009）已入库（CH-03-f）。
  final voiceChapters = {
    'ch1': 9, 'ch2': 8, 'ch3': 8,
    // CH-60-b：第 4～10 章配音（Piper，各 6 句）
    for (var i = 4; i <= 10; i++) 'ch$i': 6,
  };

  test('已入库配音：每章 mp3 数量、命名、大小与 SOURCES.md 登记一致', () {
    voiceChapters.forEach((ch, n) {
      final dir = Directory('$testVolumeDir/voice/$ch');
      final mp3 = dir
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.mp3'))
          .toList();
      expect(mp3.length, n, reason: ch);
      final src = File('$testVolumeDir/voice/$ch/SOURCES.md')
          .readAsStringSync();
      final rows = RegExp(
        '^\\| ($ch-\\d{2}) \\| (\\S+) \\| ([\\d.]+) \\| (\\d+) \\|',
        multiLine: true,
      ).allMatches(src).toList();
      expect(rows.length, n, reason: '$ch 登记行数');
      for (final m in rows) {
        final f = File('$testVolumeDir/voice/$ch/${m.group(1)}.mp3');
        expect(f.existsSync(), isTrue, reason: f.path);
        expect(f.lengthSync(), int.parse(m.group(4)!), reason: f.path);
        expect(f.lengthSync(), lessThanOrEqualTo(300 * 1024), reason: f.path);
      }
    });
  });

  test('配音数量与剧情 JSON 行数一致', () {
    voiceChapters.forEach((ch, n) {
      final j = File('$testVolumeDir/chinese-story-$ch.json')
          .readAsStringSync();
      final lines = (jsonDecode(j) as Map)['lines'] as List;
      expect(lines.length, n, reason: ch);
    });
  });

  test('pubspec 已登记册目录下 voice/ 各章目录', () {
    final p = File('pubspec.yaml').readAsStringSync();
    for (final ch in voiceChapters.keys) {
      expect(p.contains('- $testVolumeDir/voice/$ch/'), isTrue, reason: ch);
    }
  });
}
