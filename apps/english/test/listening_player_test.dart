import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/listening_player.dart';

void main() {
  test('默认 2 次，用完后不能再播', () {
    final p = ListeningPlayer();
    expect(p.remaining, 2);
    expect(p.tryPlay(), true);
    expect(p.tryPlay(), true);
    expect(p.canPlay, false);
    expect(p.tryPlay(), false);
    expect(p.played, 2);
  });
  test('次数可设，越界收敛到 1–5', () {
    expect(ListeningPlayer(playLimit: 3).remaining, 3);
    expect(ListeningPlayer(playLimit: 0).playLimit, 1);
    expect(ListeningPlayer(playLimit: 99).playLimit, maxPlayLimit);
  });
  test('语速慢、中、正常，倍速递增', () {
    expect(ListeningSpeed.slow.rate < ListeningSpeed.medium.rate, true);
    expect(ListeningSpeed.medium.rate < ListeningSpeed.normal.rate, true);
    expect(ListeningSpeed.normal.rate, 1.0);
  });
  test('换题重置次数，语速保持', () {
    final p = ListeningPlayer()..speed = ListeningSpeed.slow;
    p.tryPlay();
    p.resetForNextQuestion();
    expect(p.remaining, 2);
    expect(p.speed, ListeningSpeed.slow);
  });
}
