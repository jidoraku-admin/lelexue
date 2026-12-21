import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared/story_film/story_film_all.dart';

void main() {
  test('未打开前后端状态安全', () {
    final b = VideoPlayerStoryFilmBackend();
    expect(b.position, Duration.zero);
    expect(b.duration, Duration.zero);
    expect(b.isPlaying, false);
    expect(b.isFinished, false);
  });

  testWidgets('未打开前画面视图为空盒子', (t) async {
    final b = VideoPlayerStoryFilmBackend();
    await t.pumpWidget(
        Directionality(textDirection: TextDirection.ltr, child: b.buildView()));
    expect(find.byType(SizedBox), findsOneWidget);
  });
}
