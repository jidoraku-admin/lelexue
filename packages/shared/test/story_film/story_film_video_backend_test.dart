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
}
