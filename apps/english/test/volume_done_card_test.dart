// 整册学完：学科页出现共用的「本册学完啦」卡；考过期末则显示成绩与「换题重考」。
import 'package:flutter/services.dart' show CachingAssetBundle, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/progress_store.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/data/unit_index.dart';
import 'package:lelexue_english/data/question_type_bank.dart';
import 'package:lelexue_english/data/unit_repository.dart';
import 'package:lelexue_english/domain/lesson_catalog.dart';
import 'package:lelexue_english/ui/unit_list_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart' show SubjectCode, UserId;
import 'package:shared/exam.dart';
import 'package:shared/progress/persistent_progress_storage.dart'
    show ProgressStorageHolder;
import 'package:shared_preferences/shared_preferences.dart';

/// 把每个单元的每一课都做成「学完且练到 ≥1★」；[skipLast] 为真时最后一课不做。
Future<void> _seed({bool skipLast = false}) async {
  final units = await const UnitIndex().load();
  for (var i = 0; i < units.length; i++) {
    final unit = await const UnitRepository().load(units[i].assetPath);
    final progress = await ProgressStore(unitCode: unit.code).load();
    var banks = const <String, String>{};
    try {
      banks = await const QuestionTypeBankRepository().load(units[i].assetPath);
    } catch (_) {}
    final lessons = lessonsOf(unit, banks: banks);
    for (var j = 0; j < lessons.length; j++) {
      if (skipLast && i == units.length - 1 && j == lessons.length - 1) {
        continue;
      }
      progress.markLearned(lessons[j].number);
      for (final s in lessons[j].steps) {
        progress.record(s.level.id, 2);
      }
    }
    await ProgressStore(unitCode: unit.code).save(progress);
  }
}

Future<void> _pump(WidgetTester t, Size size) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(const MaterialApp(home: UnitListPage()));
  for (var i = 0; i < 60; i++) {
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await t.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  setUp(() {
    (rootBundle as CachingAssetBundle).clear();
    SpeechPlayer.enabled = false;
    SharedPreferences.setMockInitialValues({
      'english.firstExperience.done.v1': true,
      'english.diagnostic.done.v1': true,
    });
  });

  for (final size in const [Size(360, 640), Size(1905, 840)]) {
    testWidgets('全册每课都完成：出现「本册学完啦」和去期末考试 $size', (t) async {
      await t.runAsync(_seed);
      await _pump(t, size);
      expect(find.byKey(const Key('volume-done-card')), findsOneWidget);
      expect(find.byKey(const Key('volume-done-exam')), findsOneWidget);
      expect(find.byKey(const Key('volume-done-score')), findsNothing);
    });

    testWidgets('差最后一课：不显示 $size', (t) async {
      await t.runAsync(() => _seed(skipLast: true));
      await _pump(t, size);
      expect(find.byKey(const Key('volume-done-card')), findsNothing);
    });
  }

  testWidgets('已考过期末：显示成绩与换题重考', (t) async {
    await t.runAsync(() async {
      await _seed();
      await ExamHistoryStore(
        storage: ProgressStorageHolder.current,
        subject: SubjectCode.english,
        userId: UserId('local'),
      ).saveAttempt(
        const ExamScope.final_(),
        ExamAttempt(
          seed: 1,
          takenAt: '2026-12-31T00:00:00Z',
          score: 91,
          questionIds: const ['q1'],
          kp: const {},
        ),
      );
    });
    await _pump(t, const Size(1905, 840));
    expect(find.text('期末考试 91 分'), findsOneWidget);
    expect(find.byKey(const Key('volume-done-retake')), findsOneWidget);
    expect(find.byKey(const Key('volume-done-exam')), findsNothing);
  });
}
