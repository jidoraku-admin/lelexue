import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/exam_hall_page.dart'
    show examCaptionMinHeight;
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show AudioCaption;
import 'package:lelexue_english/data/caption_store.dart' show englishCaptions;

// EN-T-564：点「看字」展开整句时，下面的槽位和牌不能跳动（原来槽位下移 24px，学生按旧位置拖放会落空）。
void main() {
  testWidgets('看字展开前后，下面内容的位置不变', (tester) async {
    var plays = 2;
    late StateSetter set;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              set = setState;
              return Column(
                children: [
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: examCaptionMinHeight,
                    ),
                    child: AudioCaption(
                      text: 'Point to your ear. Wave your arm.',
                      playedCount: plays,
                      settings: englishCaptions,
                    ),
                  ),
                  const SizedBox(key: Key('below'), height: 10, width: 10),
                ],
              );
            },
          ),
        ),
      ),
    );
    final before = tester.getTopLeft(find.byKey(const Key('below'))).dy;
    await tester.tap(find.text('看字'));
    await tester.pump();
    expect(find.textContaining('Wave your arm'), findsOneWidget);
    expect(tester.getTopLeft(find.byKey(const Key('below'))).dy, before);
    set(() => plays = 3);
  });
}
