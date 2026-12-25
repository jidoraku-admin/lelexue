// CH-169：字与词连线的提示、讲解、结算文案要和题型一致（不再写「读」「拼音」）。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/match_session.dart';
import 'package:lelexue_chinese/domain/textbook_point_adapter.dart';
import 'package:lelexue_chinese/data/textbook_point_items.dart';
import 'package:lelexue_chinese/ui/match_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/game_kit/game_kit.dart';

MatchConfig _cfg() => MatchConfig(
  pairs: [
    (GameItem(id: 'a', prompt: '凤'), GameItem(id: 'a', prompt: '（ ）凰')),
    (GameItem(id: 'b', prompt: '坡'), GameItem(id: 'b', prompt: '山（ ）')),
  ],
  onAnswer: (_) {},
);

void main() {
  test('fillWordBlank 把字补进空缺', () {
    expect(fillWordBlank('（ ）凰', '凤'), '凤凰');
    expect(fillWordBlank('山（ ）', '坡'), '山坡');
  });

  test('isWordLinkGroup：右列带空缺的是字词连线，拼音连线不是', () {
    TextbookPointGroup g(String right) => TextbookPointGroup(
      id: 'g',
      unit: 1,
      page: 'P1',
      point: 'x',
      template: 'pinyin-match',
      items: [
        TextbookPointItem(id: 'i', question: 'q', pairs: [('凤', right)]),
      ],
    );
    expect(isWordLinkGroup(g('（ ）凰')), isTrue);
    expect(isWordLinkGroup(g('fèng')), isFalse);
  });

  testWidgets('字词连线：提示、答错讲解、结算都说「补进」', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        home: MatchPage(
          config: _cfg(),
          kind: MatchKind.word,
          rightOrder: const [0, 1],
        ),
      ),
    );
    expect(find.text('先点一个字，再点它能补进的词语'), findsOneWidget);
    // 故意配错：凤 ↔ 山（ ）
    await tester.tap(find.byKey(const ValueKey('left-a')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('right-b')));
    await tester.pump();
    expect(find.text('再想想，这个字补进哪个词最合适'), findsWidgets);
    expect(find.textContaining('读「'), findsNothing);
    expect(find.textContaining('「凤」补进「（ ）凰」，合起来是「凤凰」'), findsOneWidget);
  });
}
