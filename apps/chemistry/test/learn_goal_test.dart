import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/learn/learn_data.dart';
import 'package:lelexue_chemistry/learn/learn_progress.dart';
import 'package:lelexue_chemistry/slices/learn/learn_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';

// C-IN-26：本课学习目标「学完你能……」，数据驱动；缺数据不显示、不报错。
String _unit({String? goal}) {
  final lesson = <String, Object?>{
    'lessonId': 'chemistry.g9.v1.u01.l1',
    'screens': [
      {'type': 'card', 'text': '第一屏'},
      {'type': 'card', 'text': '第二屏'},
    ],
  };
  if (goal != null) lesson['goal'] = goal;
  return jsonEncode({
    'source': '测试数据',
    'authored_by': 'human',
    'lessons': [lesson],
  });
}

Future<void> _open(WidgetTester tester, String raw) async {
  final lesson = parseLearnUnit(raw)['u01.l1']!;
  final progress = LearnProgress(
    storage: InMemoryProgressStorage(),
    userId: UserId('u-goal'),
  );
  await tester.pumpWidget(
    MaterialApp(
      home: LearnPage(lesson: lesson, title: '课', progress: progress),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('第一屏显示学习目标，翻页后不再显示', (tester) async {
    await _open(tester, _unit(goal: '学完你能：说出两种变化的区别。'));
    expect(find.byKey(const Key('learn-goal')), findsOneWidget);
    expect(find.text('学完你能：说出两种变化的区别。'), findsOneWidget);
    await tester.tap(find.byKey(const Key('learn-next')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('learn-goal')), findsNothing);
  });

  testWidgets('缺目标数据不显示也不报错', (tester) async {
    await _open(tester, _unit());
    expect(find.byKey(const Key('learn-goal')), findsNothing);
    expect(find.byKey(const Key('learn-progress')), findsOneWidget);
  });

  test('goal 类型错误被拒', () {
    final m = jsonDecode(_unit()) as Map<String, dynamic>;
    (m['lessons'] as List)[0]['goal'] = 5;
    expect(() => parseLearnUnit(jsonEncode(m)), throwsFormatException);
  });
}
