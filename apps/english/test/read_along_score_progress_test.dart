import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/ui/read_along_score_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';

/// 无评分能力时自评推进，一局结束后已学句子写入共通进度。
void main() {
  SpeechPlayer.enabled = false;
  testWidgets('整句跟读：一局结束把已学句子写入共通进度', (t) async {
    final storage = InMemoryProgressStorage();
    final uid = UserId('u1');
    await t.pumpWidget(
      MaterialApp(
        home: ReadAlongScorePage(
          assetPath: 'assets/data/pep/unit1.json',
          userId: uid,
          storage: storage,
        ),
      ),
    );
    final key = ProgressKey(
      subject: SubjectCode.english,
      userId: uid,
      scope: 'english.read_along_score',
    );
    final done = find.byKey(const ValueKey('read-along-score-result'));
    for (var i = 0; i < 80 && done.evaluate().isEmpty; i++) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await t.pump(const Duration(milliseconds: 100));
      final self = find.byKey(const Key('ras-self'));
      if (self.evaluate().isNotEmpty) {
        await t.tap(self);
      } else {
        // 选句子：随手点第一个，错两次也会往下走。
        final opt = find.byWidgetPredicate(
          (w) =>
              w.key is ValueKey &&
              '${(w.key as ValueKey).value}'.startsWith('ras-opt-'),
        );
        if (opt.evaluate().isNotEmpty) await t.tap(opt.first);
      }
    }
    expect(done, findsOneWidget);
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    final saved = await storage.read(key);
    expect(saved, isNotNull);
    expect(saved, contains('unit1'));
  });
}
