import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

Widget _host(Widget child) => MaterialApp(
    home: Scaffold(body: Center(child: SingleChildScrollView(child: child))));

void main() {
  const ramp = [
    Color(0xFFF2EFE6),
    Color(0xFFE8DCB8),
    Color(0xFFC9D9C1),
    Color(0xFFB7CBD9)
  ];

  group('BeltSpec.forSegment', () {
    test('段数在色阶内取对应色、无细纹', () {
      final b = BeltSpec.forSegment(ramp: ramp, segment: 3, label: '青布带');
      expect(b.color, ramp[2]);
      expect(b.stripes, 0);
    });
    test('超出色阶沿用最后一色并加细纹', () {
      expect(
          BeltSpec.forSegment(ramp: ramp, segment: 4, label: 'x').stripes, 0);
      expect(
          BeltSpec.forSegment(ramp: ramp, segment: 5, label: 'x').stripes, 0);
      final b = BeltSpec.forSegment(ramp: ramp, segment: 8, label: 'x');
      expect(b.color, ramp.last);
      expect(b.stripes, 1);
    });
  });

  group('ResolvedAvatar', () {
    test('缺失或类别不符的 partId 回退默认部件，不报错', () {
      final r = ResolvedAvatar.of(
          const AvatarSelection(chosen: {
            AvatarCategory.hair: 'avatar.gone.99',
            AvatarCategory.skin: 'avatar.hair.01'
          }),
          kDefaultAvatarParts);
      expect(r.byCategory[AvatarCategory.hair]!.partId, 'avatar.hair.01');
      expect(r.byCategory[AvatarCategory.skin]!.partId, 'avatar.skin.01');
    });
    test('配饰最多 3 个且去重、忽略未知', () {
      final parts = [
        for (var i = 1; i <= 5; i++)
          AvatarPartDef(
              partId: 'a.$i', category: AvatarCategory.accessory, name: 'n'),
      ];
      final r = ResolvedAvatar.of(
          const AvatarSelection(
              accessories: ['a.1', 'a.1', 'a.2', 'zz', 'a.3', 'a.4']),
          parts);
      expect(r.accessories.map((p) => p.partId), ['a.1', 'a.2', 'a.3']);
    });
    test('首批部件 id 唯一，只有一件需解锁', () {
      expect(kDefaultAvatarParts.where((p) => !p.isDefault).length, 1);
      expect(kDefaultAvatarParts.map((p) => p.partId).toSet().length,
          kDefaultAvatarParts.length);
    });
  });

  group('RankStrip', () {
    test('rankText：0 段显示入学，否则 称号·N段', () {
      expect(
          RankStrip.rankText(
              const SubjectRankEntry(subject: 'math', subjectName: '数学')),
          '入学');
      expect(
          RankStrip.rankText(const SubjectRankEntry(
              subject: 'math', subjectName: '数学', titleName: '秀才', segment: 4)),
          '秀才·四段');
      expect(RankStrip.segmentText(12), '12段');
    });
    testWidgets('每科一格，可点且回调学科', (tester) async {
      String? tapped;
      await tester.pumpWidget(_host(RankStrip(
        entries: const [
          SubjectRankEntry(
              subject: 'math', subjectName: '数学', titleName: '童生', segment: 3),
          SubjectRankEntry(subject: 'english', subjectName: '英语'),
        ],
        onTap: (s) => tapped = s,
      )));
      expect(find.text('童生·三段'), findsOneWidget);
      expect(find.text('入学'), findsOneWidget);
      await tester.tap(find.text('童生·三段'));
      expect(tapped, 'math');
    });
  });

  testWidgets('AvatarView 绘制、乐乐在场、读屏含束带名', (tester) async {
    final h = tester.ensureSemantics();
    await tester.pumpWidget(_host(AvatarView(
      selection: const AvatarSelection(
          chosen: {AvatarCategory.hair: 'avatar.hair.03'},
          accessories: ['avatar.acc.01']),
      belt: BeltSpec.forSegment(ramp: ramp, segment: 2, label: '麻黄带'),
    )));
    expect(find.byType(Mascot), findsOneWidget);
    expect(find.bySemanticsLabel('我的形象，佩戴麻黄带'), findsOneWidget);
    expect(tester.takeException(), isNull);
    h.dispose();
  });

  testWidgets('AvatarView 可关闭乐乐；BeltView 显示文字', (tester) async {
    await tester.pumpWidget(_host(Column(children: [
      const AvatarView(selection: AvatarSelection(), showCompanion: false),
      BeltView(belt: BeltSpec(color: ramp[0], stripes: 2, label: '素布带')),
    ])));
    expect(find.byType(Mascot), findsNothing);
    expect(find.text('素布带'), findsOneWidget);
  });

  testWidgets('PromotionCeremony 展示段位与束带，按钮触发 onDone', (tester) async {
    var done = 0;
    await tester.pumpWidget(_host(PromotionCeremony(
      entry: const SubjectRankEntry(
          subject: 'math', subjectName: '数学', titleName: '童生', segment: 1),
      belt: BeltSpec(color: ramp[0], label: '素布带'),
      academyName: '蒙馆',
      onDone: () => done++,
    )));
    expect(find.text('入学蒙馆！'), findsOneWidget);
    expect(find.text('数学 童生·一段'), findsOneWidget);
    expect(find.text('素布带'), findsOneWidget);
    expect(
        tester.getSize(find.byType(LxButton)).height, greaterThanOrEqualTo(44));
    await tester.tap(find.text('收下'));
    expect(done, 1);
  });

  test('部件名无考试字眼', () {
    for (final p in kDefaultAvatarParts) {
      for (final w in ['赶考', '考场', '考官']) {
        expect(p.name.contains(w), isFalse);
      }
    }
  });
}
