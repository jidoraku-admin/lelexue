import 'package:flutter_test/flutter_test.dart';

import 'toc_fixture.dart';

import 'package:lelexue_chinese/data/unit_loader.dart';
import 'package:lelexue_chinese/domain/textbook_toc.dart';
import 'package:lelexue_chinese/entry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/subject_code.dart';
import 'package:shared/core/user_id.dart';

// CH-17-c：hub 登录后进入语文入口的端到端流程（S-18-g）。
// 使用真实第 1 单元数据：入口收到 UserId，进入玩法页后可返回，再由返回键通知 hub。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('登录用户进入语文入口，打开玩法再返回，最后退出到 hub', (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 1800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.binding.setSurfaceSize(const Size(900, 2400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    var exited = 0;
    final uid = UserId('s-e2e');
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: ElevatedButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => buildSubjectEntry(
                    tocLoader: testTocLoader,
                    userId: uid,
                    subject: SubjectCode.chinese,
                    onExit: () {
                      exited++;
                      Navigator.of(context).pop();
                    },
                    loader: () => loadUnitData(1),
                  ),
                ),
              ),
              child: const Text('语文'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('语文'));
    await tester.pumpAndSettle();
    // 真实资源读取不走假时钟：给它一点真实时间，再继续排帧（题库加了知识点字段后文件更大，时序更紧）。
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 800)),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('乐乐学·语文'), findsOneWidget);
    expect(tester.widget<ChineseEntry>(find.byType(ChineseEntry)).userId, uid);
    expect(
      find.text(
        '${testToc().volumeName} · ${chineseUnitLabel(testToc().unitNumbers.first)}',
      ),
      findsOneWidget,
    );

    // 进入字音配对玩法，再回到入口，UserId 保持不变。
    await tester.tap(find.byKey(const ValueKey('lesson-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('step-match')));
    await tester.pumpAndSettle();
    expect(find.text('乐乐学·语文'), findsNothing);
    Navigator.of(tester.element(find.byType(Scaffold).last)).pop();
    await tester.pumpAndSettle();
    expect(tester.widget<ChineseEntry>(find.byType(ChineseEntry)).userId, uid);
    expect(exited, 0);

    // 返回键：通知 hub 并回到首页。
    await tester.tap(find.byKey(const Key('lesson-close')));
    await tester.pumpAndSettle();
    expect(exited, 1);
    expect(find.byType(ChineseEntry), findsNothing);
    expect(find.text('语文'), findsOneWidget);
  });
}
