import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/learn/learn_data.dart';
import 'package:lelexue_chemistry/learn/learn_progress.dart';
import 'package:lelexue_chemistry/slices/learn/learn_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';
import 'package:shared/widgets/widgets.dart';

// C-IN-40：「学」页有进度条（LessonScaffold 游标），讲解屏补配图，下半屏不留白。
Future<void> _open(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final raw = jsonEncode({
    'source': '测试数据',
    'authored_by': 'human',
    'lessons': [
      {
        'lessonId': 'chemistry.g9.v1.u01.l1',
        'screens': [
          {'type': 'card', 'text': '第一屏'},
          {'type': 'card', 'text': '第二屏'},
        ],
      },
    ],
  });
  final lesson = parseLearnUnit(raw)['u01.l1']!;
  final progress = LearnProgress(
    storage: InMemoryProgressStorage(),
    userId: UserId('u-v2'),
  );
  await tester.pumpWidget(
    MaterialApp(
      home: LearnPage(lesson: lesson, title: '课', progress: progress),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  for (final size in [const Size(390, 844), const Size(1280, 800)]) {
    testWidgets('学页 ${size.width.toInt()} 宽：进度条随屏数前进，有配图', (tester) async {
      await _open(tester, size);
      expect(find.byType(LessonProgressBar), findsOneWidget);
      expect(
        find.byKey(const Key('learn-illustration')).evaluate().length +
            find.byKey(const Key('learn-stage')).evaluate().length,
        1,
        reason: '有场景图的课出场景图，否则出主插画',
      );
      expect(find.text('第 1 / 2 屏'), findsOneWidget);
      await tester.tap(find.byKey(const Key('learn-next')));
      await tester.pumpAndSettle();
      expect(find.text('第 2 / 2 屏'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
