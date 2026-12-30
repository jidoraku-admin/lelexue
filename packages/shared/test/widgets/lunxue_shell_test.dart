import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

const _banned = ['赶考', '考场', '考试', '考官', '重考', '大考', '倒计时', '排名'];

List<LunxueItem> items(int n) => [
      for (var i = 0; i < n; i++)
        LunxueItem(
          id: 'q$i',
          knowledgePointId: 'kp$i',
          builder: (c, answer) => Column(
            children: [
              Text('题$i'),
              TextButton(onPressed: () => answer(true), child: Text('对$i')),
              TextButton(onPressed: () => answer(false), child: Text('错$i')),
            ],
          ),
        ),
    ];

Future<void> pump(WidgetTester t, Widget w) async {
  t.view.physicalSize = const Size(800, 1600);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(home: Scaffold(body: w)));
}

void expectNoBanned(WidgetTester t) {
  for (final w in t.widgetList<Text>(find.byType(Text))) {
    final s = w.data ?? '';
    for (final b in _banned) {
      expect(s.contains(b), isFalse, reason: '出现禁用字样 $b：$s');
    }
  }
}

void main() {
  test('过关线：6 题 0.67 → 5', () {
    expect(lunxuePassLine(6, 0.67), 5);
    expect(lunxuePassLine(10, 0.5), 5);
    expect(lunxuePassLine(0, 0.7), 0);
  });

  testWidgets('通过：答对即出招，结果回调并显示奖励，无禁用字样', (t) async {
    LunxueResult? res;
    await pump(
      t,
      LunxueHall(
        items: items(2),
        passRatio: 0.5,
        examinerName: '视视',
        passedReward: const Text('得到古籍页'),
        onFinished: (r) => res = r,
      ),
    );
    expect(find.textContaining('论学台 · 第 1 / 2 题'), findsOneWidget);
    await t.tap(find.text('对0'));
    await t.pump();
    expect(find.text('好招！答对了。'), findsOneWidget);
    expectNoBanned(t);
    await t.tap(find.text('下一题'));
    await t.pump();
    await t.tap(find.text('错1'));
    await t.pump();
    await t.tap(find.text('看结果'));
    await t.pump();
    expect(res!.passed, isTrue);
    expect(res!.correct, 1);
    expect(find.text('得到古籍页'), findsOneWidget);
    expectNoBanned(t);
  });

  testWidgets('未通过：不扣东西、提示温习、可重来；重复作答只记第一次', (t) async {
    LunxueResult? res;
    var retake = 0;
    await pump(
      t,
      LunxueHall(
        items: items(2),
        passRatio: 1,
        examinerName: '视视',
        kpNames: const {'kp0': '俯观镜'},
        passedReward: const Text('不应出现'),
        onFinished: (r) => res = r,
        onRetake: () => retake++,
      ),
    );
    await t.tap(find.text('错0'));
    await t.pump();
    await t.tap(find.text('对0')); // 第二次回报被忽略
    await t.pump();
    await t.tap(find.text('下一题'));
    await t.pump();
    await t.tap(find.text('对1'));
    await t.pump();
    await t.tap(find.text('看结果'));
    await t.pump();
    expect(res!.passed, isFalse);
    expect(res!.correct, 1);
    expect(res!.wrongKps, ['kp0']);
    expect(find.text('回去温习：俯观镜'), findsOneWidget);
    expect(find.text('已得到的都还在，不扣任何东西。'), findsOneWidget);
    expect(find.text('不应出现'), findsNothing);
    expectNoBanned(t);
    await t.tap(find.text('重来一次'));
    expect(retake, 1);
  });

  testWidgets('结业论学文案；无题时友好提示', (t) async {
    await pump(
      t,
      LunxueHall(
        items: items(1),
        passRatio: 1,
        isFinal: true,
        examinerName: '视视',
        onFinished: (_) {},
      ),
    );
    expect(find.textContaining('结业论学 · 第 1 / 1 题'), findsOneWidget);
    await pump(
      t,
      LunxueHall(
        items: const [],
        passRatio: 1,
        examinerName: '视视',
        onFinished: (_) {},
      ),
    );
    expect(find.textContaining('还没有题目'), findsOneWidget);
  });

  testWidgets('结业文书无姓名字段；秘籍缺页显示待补', (t) async {
    await pump(
      t,
      Column(
        children: [
          CertificateCard(
            sealLabel: '蒙馆印',
            titleName: '童生',
            volumeName: '三年级上册',
            date: DateTime(2026, 12, 21),
          ),
          const Expanded(
            child: CodexBookView(
              title: '观象册',
              pages: [
                CodexPageData(pageId: 'p1', title: '第一单元', summary: ['要点甲']),
                CodexPageData(pageId: 'p2', title: '第二单元', summary: ['要点乙']),
              ],
              ownedPageIds: {'p1'},
            ),
          ),
        ],
      ),
    );
    expect(find.text('2026年12月21日'), findsOneWidget);
    expect(find.text('蒙馆印'), findsOneWidget);
    expect(find.text('· 要点甲'), findsOneWidget);
    expect(find.text('第二单元（待补）'), findsOneWidget);
    expectNoBanned(t);
  });

  testWidgets('结业文书可保存与分享，装扮卡可穿上，先生形象可用 AvatarView', (t) async {
    final saved = <int>[];
    var worn = false;
    await t.runAsync(() async {
      await pump(
        t,
        Column(
          children: [
            ShareableCertificate(
              certificate: CertificateCard(
                sealLabel: '太学',
                titleName: '童生',
                volumeName: '七上',
                date: DateTime(2026, 12, 21),
                avatar: const AvatarView(selection: AvatarSelection()),
              ),
              onSave: (b) => saved.add(b.length),
            ),
            ExclusiveOutfitCard(
              outfitName: '青衿',
              preview: const AvatarView(selection: AvatarSelection()),
              onWear: () => worn = true,
            ),
          ],
        ),
      );
      await t.pump();
      expect(find.text('分享文书'), findsNothing);
      await t.tap(find.text('保存文书'));
      await Future<void>.delayed(const Duration(milliseconds: 300));
      await t.tap(find.text('穿上'));
    });
    expect(saved.length, 1);
    expect(saved.first, greaterThan(100));
    expect(worn, isTrue);
    expectNoBanned(t);
  });
}
