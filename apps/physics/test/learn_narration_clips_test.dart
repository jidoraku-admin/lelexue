import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/core/physics_assets.dart';
import 'package:lelexue_physics/learn/learn_data.dart';
import 'package:lelexue_physics/learn/learn_page.dart';
import 'package:shared/narration/packaged_clips.dart';

// 学页配音接入：页面交给朗读的原文，指纹必须和清单（docs/data/narration/physics-narration.json）一致，
// 否则录好的 mp3 找不到。清单由 scripts/narration/export_narration.py 生成。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('每屏朗读原文的指纹，都在配音清单里（改了旁白要重新导出清单、重录）', () {
    final doc = jsonDecode(
      File('../../docs/data/narration/physics-narration.json')
          .readAsStringSync(),
    ) as Map<String, dynamic>;
    final listed = {for (final it in doc['items'] as List) it['fp'] as String};
    final used = <String>{};
    for (var n = 1; n <= 6; n++) {
      for (final l in parseLearnChapter(
        File('assets/pep/g8a/learn/ch0$n.json').readAsStringSync(),
      )) {
        for (final s in l.screens) {
          used.add(narrationFingerprint(learnSpokenText(s)));
        }
      }
    }
    expect(used.difference(listed), isEmpty, reason: '页面有、清单没有');
    expect(listed.difference(used), isEmpty, reason: '清单有、页面没有');
  });

  test('配音清单资源已打包、能按物理资源路径读到；清单里每个文件都存在', () async {
    final b = PhysicsAssetBundle(rootBundle);
    final raw = await b.loadString('assets/narration/physics/manifest.json');
    final m = jsonDecode(raw) as Map<String, dynamic>;
    for (final f in m.values) {
      expect(
        File('assets/narration/physics/$f').existsSync(),
        isTrue,
        reason: '清单指到不存在的文件 $f',
      );
    }
  });

  test('检查屏的朗读文字只有题干，不含任何选项（选项洗牌后顺序对不上，也不能先念答案）', () {
    var checks = 0;
    for (var n = 1; n <= 6; n++) {
      for (final l in parseLearnChapter(
        File('assets/pep/g8a/learn/ch0$n.json').readAsStringSync(),
      )) {
        for (var i = 0; i < l.screens.length; i++) {
          final s = l.screens[i];
          if (s.type != LearnScreenType.check) continue;
          checks++;
          final t = learnSpokenText(s);
          final i0 = i;
          expect(t, s.check!.stem, reason: '${l.lessonId}#${i + 1}');
          expect(
            t.contains(s.check!.options.join('；')),
            isFalse,
            reason: '${l.lessonId}#${i0 + 1} 朗读文字里带了选项',
          );
        }
      }
    }
    expect(checks, greaterThan(20));
  });
}
