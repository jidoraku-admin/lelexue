import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/learn/learn_data.dart';
import 'package:lelexue_chemistry/learn/learn_progress.dart';
import 'package:lelexue_chemistry/slices/learn/learn_page.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';

// C-IN-100：学页「下一屏」固定可见、能点到底；学页字符串不含开发备注。
const _dir = 'assets/rj/g9a/learn';
const _banned = ['沿用', 'C-R', 'C-IN', '随 C', '占位', 'TODO'];

void _scan(Object? v, String where, List<String> bad) {
  if (v is String) {
    for (final b in _banned) {
      if (v.contains(b)) bad.add('$where: $v');
    }
  } else if (v is List) {
    for (final e in v) {
      _scan(e, where, bad);
    }
  } else if (v is Map) {
    v.forEach((k, e) {
      // 数据来源与内部备注字段不展示给学生。
      if (k == 'source' ||
          k == 'authored_by' ||
          k == 'note' ||
          k == 'schemaNote') {
        return;
      }
      _scan(e, where, bad);
    });
  }
}

void _inView(WidgetTester tester, Finder f, Size size) {
  final r = tester.getRect(f);
  expect(r.bottom <= size.height && r.top >= 0, isTrue, reason: '$r');
}

void main() {
  test('学页字符串（单元数据与讲解脚本）不含开发备注', () {
    final bad = <String>[];
    for (final f in Directory(_dir).listSync().whereType<File>()) {
      if (!f.path.endsWith('.json') || f.path.contains('film_manifest')) {
        continue;
      }
      _scan(jsonDecode(f.readAsStringSync()), f.path, bad);
    }
    expect(bad, isEmpty);
  });

  for (final size in const [Size(390, 844), Size(1280, 800)]) {
    testWidgets(
      'u01.l1 点下一屏到最后一屏 ${size.width.toInt()}x${size.height.toInt()}',
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final lib = parseLearnUnit(
          File('$_dir/unit01.json').readAsStringSync(),
        );
        final lesson = lib['u01.l1']!;
        final progress = LearnProgress(
          storage: InMemoryProgressStorage(),
          userId: UserId('u-c-in-100'),
        );
        await tester.pumpWidget(
          MaterialApp(
            home: LearnPage(lesson: lesson, title: '课题 1', progress: progress),
          ),
        );
        await tester.pump();
        final n = lesson.screens.length;
        for (var i = 0; i < n; i++) {
          final s = lesson.screens[i];
          if (s.type == LearnScreenType.check) {
            await tester.tap(
              find.byKey(Key('learn-option-${s.check!.answer}')),
            );
            await tester.pump();
          }
          final key = i == n - 1 ? 'learn-finish' : 'learn-next';
          final b = find.byKey(Key(key));
          expect(b, findsOneWidget, reason: '第 ${i + 1} 屏');
          _inView(tester, b, size);
          if (i < n - 1) {
            await tester.tap(b);
            await tester.pump();
          }
        }
      },
    );
  }
}
