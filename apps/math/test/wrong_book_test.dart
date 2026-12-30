import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/learn/wrong_book.dart';
import 'package:lelexue_math/unit01/judge.dart';
import 'package:lelexue_math/unit01/unit01_page.dart';
import 'package:material_ui/material_ui.dart';

// MA-46-e：错题回收小关的数据（答错入本、答对移出、最多 3 题）。
Unit01Item _item(String id) => Unit01Item(
  id: id,
  game: 'match_viewpoint',
  prompt: '题 $id',
  answer: '对',
  distractors: const ['错'],
);

void main() {
  test('答错加入，答对移出，空课删除，不改入参', () {
    final a = recordWrongBook({}, 'L1', 'q1', false);
    expect(a['L1'], {'q1'});
    final b = recordWrongBook(a, 'L1', 'q1', true);
    expect(b.containsKey('L1'), false);
    expect(a['L1'], {'q1'});
  });

  test('回收题按题库顺序、最多 3 道', () {
    final items = ['a', 'b', 'c', 'd', 'e'].map(_item).toList();
    final r = recycleItems(items, {'e', 'b', 'c', 'd'}, (i) => i.id);
    expect(r.map((i) => i.id), ['b', 'c', 'd']);
    expect(recycleItems(items, <String>{}, (i) => i.id), isEmpty);
  });

  testWidgets('首次作答回调题号与对错', (tester) async {
    final got = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Unit01Page(
            items: [_item('math.g3.v1.u01.k001')],
            showConcepts: false,
            onItemResult: (id, ok) => got.add('$id:$ok'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('错').first);
    await tester.pump();
    await tester.tap(find.text('对').first);
    await tester.pump();
    expect(got, ['math.g3.v1.u01.k001|题 math.g3.v1.u01.k001:false']);
  });
}
