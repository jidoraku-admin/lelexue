
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_hub/main.dart';
import 'package:lelexue_hub/registry.dart';
import 'package:shared/core/stage.dart';
import 'package:shared/core/subject_code.dart';
import 'package:shared/core/user_id.dart';

void main() {
  test('注册表顺序固定为英语、数学、语文、物理、化学', () {
    expect(
      subjectRegistry.map((m) => m.code).toList(),
      [
        SubjectCode.english,
        SubjectCode.math,
        SubjectCode.chinese,
        SubjectCode.physics,
        SubjectCode.chemistry,
      ],
    );
  });

  test('五个学科均已登记入口（entry 非 null）', () {
    for (final m in subjectRegistry) {
      expect(m.entry, isNotNull, reason: '${m.displayName} 未登记入口');
    }
  });

  test('findSubject 按 wireName 查找，未知返回 null', () {
    expect(findSubject('english')?.displayName, '英语');
    expect(findSubject('biology'), isNull);
  });

  testWidgets('入口页显示五张学科卡片', (tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1200));
    await tester.pumpWidget(const HubApp());
    for (final name in ['英语', '数学', '语文', '物理', '化学']) {
      expect(find.text(name), findsOneWidget);
    }
  });

  group('SubjectModule.build 学段参数（S-19-a）', () {
    final uid = UserId('u1');
    test('只有旧入口时忽略 stage', () {
      var called = false;
      final m = SubjectModule(
        code: SubjectCode.math,
        displayName: '数学',
        entry: ({required userId, required subject, required onExit}) {
          called = true;
          return const SizedBox();
        },
      );
      expect(m.build(userId: uid, onExit: () {}, stage: Stage.junior), isNotNull);
      expect(called, isTrue);
    });

    test('有 stagedEntry 时优先并传入 stage', () {
      Stage? got = Stage.senior;
      final m = SubjectModule(
        code: SubjectCode.english,
        displayName: '英语',
        entry: ({required userId, required subject, required onExit}) =>
            throw StateError('不应调用旧入口'),
        stagedEntry: ({required userId, required subject, required onExit, stage}) {
          got = stage;
          return const SizedBox();
        },
      );
      m.build(userId: uid, onExit: () {}, stage: Stage.primary);
      expect(got, Stage.primary);
      m.build(userId: uid, onExit: () {});
      expect(got, isNull);
    });

    test('无入口返回 null', () {
      const m = SubjectModule(code: SubjectCode.physics, displayName: '物理');
      expect(m.hasEntry, isFalse);
      expect(m.build(userId: uid, onExit: () {}), isNull);
    });
  });
}
