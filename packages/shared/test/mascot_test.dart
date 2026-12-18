import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared/widgets/widgets.dart';

void main() {
  for (final pose in MascotPose.values) {
    testWidgets('吉祥物姿势可加载：${pose.name}', (tester) async {
      await tester.pumpWidget(
        MaterialApp(home: Center(child: Mascot(pose, size: 120))),
      );
      await tester.pump();
      expect(find.byType(Mascot), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  for (final code in kSubjectIllustrationCodes) {
    testWidgets('学科主插画可加载：$code', (tester) async {
      await tester.pumpWidget(
        MaterialApp(home: Center(child: SubjectIllustration(code))),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('空状态插画与标志可加载', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Column(children: [EmptyStateIllustration(), LelexueLogo()]),
      ),
    );
    await tester.pump();
    expect(find.text('乐乐学'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('资源文件齐全且无动画/脚本（0043）', () {
    final names = [
      for (final p in MascotPose.values) p.asset,
      for (final c in kSubjectIllustrationCodes) 'subject_$c',
      'empty_state',
      'logo_avatar',
    ];
    for (final n in names) {
      final f = File('assets/brand/$n.svg');
      expect(f.existsSync(), isTrue, reason: n);
      final t = f.readAsStringSync();
      expect(t.contains('<animate'), isFalse, reason: n);
      expect(t.contains('<script'), isFalse, reason: n);
    }
  });
}
