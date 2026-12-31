// 学页每一屏交给朗读的原文，指纹必须都在配音清单里（否则录好的 mp3 找不到，只能退回设备朗读）。
// 清单由 scripts/narration/export_narration.py 生成。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/learn/learn_data.dart';
import 'package:lelexue_chemistry/learn/learn_progress.dart';
import 'package:lelexue_chemistry/learn/learn_speaker.dart';
import 'package:lelexue_chemistry/slices/learn/learn_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/narration/packaged_clips.dart';
import 'package:shared/progress/progress_store.dart';

class _Fake implements LearnSpeaker {
  final said = <String>[];
  @override
  bool get supported => true;
  @override
  void speak(String text) => said.add(text);
  @override
  void stop() {}
}

void main() {
  testWidgets('每一屏朗读原文的指纹都在配音清单和 manifest 里', (t) async {
    t.view.physicalSize = const Size(1905, 840);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    final doc = jsonDecode(
      File('../../docs/data/narration/chemistry-narration.json')
          .readAsStringSync(),
    ) as Map<String, dynamic>;
    final listed = {for (final it in doc['items'] as List) it['fp'] as String};
    final manifest = jsonDecode(
      File('assets/narration/chemistry/manifest.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final lib = <String, LearnLesson>{};
    for (var u = 1; u <= 7; u++) {
      lib.addAll(
        parseLearnUnit(
          File('assets/rj/g9a/learn/unit0$u.json').readAsStringSync(),
        ),
      );
    }
    final used = <String>{};
    final bad = <String>[];
    final noClip = <String>{};
    for (final e in lib.entries) {
      final fake = _Fake();
      await t.pumpWidget(
        MaterialApp(
          key: UniqueKey(),
          home: LearnPage(
            lesson: e.value,
            title: e.key,
            speaker: fake,
            progress: LearnProgress(
              storage: InMemoryProgressStorage(),
              userId: UserId('u-${e.key}'),
            ),
          ),
        ),
      );
      await t.pump(const Duration(milliseconds: 100));
      final ex = find.byKey(const Key('learn-explain-speak'));
      if (ex.evaluate().isNotEmpty) {
        await t.tap(ex.first, warnIfMissed: false);
        await t.pump();
      }
      for (final s in e.value.screens) {
        final btn = find.byKey(const Key('learn-speak'));
        if (btn.evaluate().isNotEmpty) {
          await t.ensureVisible(btn.first);
          await t.tap(btn.first, warnIfMissed: false);
          await t.pump();
        }
        if (s.type == LearnScreenType.check) {
          await t.tap(find.byKey(Key('learn-option-${s.check!.answer}')));
          await t.pump();
        }
        final next = find.byKey(const Key('learn-next'));
        if (next.evaluate().isNotEmpty) {
          await t.ensureVisible(next);
          await t.tap(next, warnIfMissed: false);
          await t.pump(const Duration(milliseconds: 50));
        }
      }
      for (final text in fake.said) {
        final fp = narrationFingerprint(text);
        used.add(fp);
        if (!listed.contains(fp)) {
          bad.add(
            '${e.key} 清单里没有：${text.substring(0, text.length.clamp(0, 20))}',
          );
        } else if (!manifest.containsKey(fp)) {
          noClip.add(fp);
        }
      }
    }
    expect(bad, isEmpty, reason: bad.take(15).join('\n'));
    // 旁白改字后新指纹暂时没有录音（退回设备朗读），补录后清零；数量不应多。
    expect(
      noClip.length,
      lessThanOrEqualTo(8),
      reason: '缺录音的指纹 ${noClip.length} 条',
    );
    // 清单里多出来的只能是检查屏的标题（如「小检查」）和「本课题要点」标题：页面不单念它们，多录无害。
    final unused = (doc['items'] as List).where(
      (i) =>
          !used.contains(i['fp']) &&
          i['kind'] != 'check' &&
          i['kind'] != 'explain' &&
          (i['text'] as String).length > 8,
    );
    expect(
      unused,
      isEmpty,
      reason: unused.map((i) => '${i['lesson']}:${i['kind']}').join(' '),
    );
  });

  test('讲解卡朗读原稿，指纹与清单里的 explain 条目一致（屏上的操作提示不参与）', () {
    final doc = jsonDecode(
      File('../../docs/data/narration/chemistry-narration.json')
          .readAsStringSync(),
    ) as Map<String, dynamic>;
    final listed = {
      for (final it in doc['items'] as List)
        if (it['kind'] == 'explain') it['fp'] as String,
    };
    final raw = jsonDecode(
      File('assets/rj/g9a/learn/explain_scripts.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    var n = 0;
    for (final l in raw['lessons'] as List) {
      final sc = l['script'] as Map<String, dynamic>?;
      if (sc == null || sc['what'] == null) continue;
      final text = '${sc['what']}。${sc['why'] ?? ''}。${sc['demo'] ?? ''}';
      expect(listed, contains(narrationFingerprint(text)));
      n++;
    }
    expect(n, greaterThan(20));
  });
}
