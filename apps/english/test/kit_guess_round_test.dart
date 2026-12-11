import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/game_item.dart';
import 'package:lelexue_english/domain/kit_guess_round.dart';

List<GameItem> _items() => const [
  GameItem(id: 'hello', text: 'hello', label: '你好', detail: '你好'),
  GameItem(id: 'hi', text: 'hi', label: '嗨', detail: '嗨'),
  GameItem(id: 'good night', text: 'good night', label: '晚安', detail: '晚安'),
  GameItem(id: 'goodbye', text: 'goodbye', label: '再见', detail: '再见'),
];

void main() {
  test('提问收窄候选，猜中获胜', () {
    final r = KitGuessRound(items: _items(), secretIndex: 2);
    final q = r.availableQuestions().firstWhere((q) => q.text.contains('词组'));
    expect(r.ask(q), isTrue);
    expect(r.candidates.map((c) => c.id), ['good night']);
    expect(r.guess(_items()[2]), isTrue);
    expect(r.isWon, isTrue);
    expect(r.isOver, isTrue);
    expect(r.reveal().id, 'good night');
  });

  test('猜错只排除该词并算一次提问，不结束', () {
    final r = KitGuessRound(items: _items(), secretIndex: 2);
    expect(r.guess(_items()[0]), isFalse);
    expect(r.asked, 1);
    expect(r.isOver, isFalse);
    expect(r.candidatesContain(_items()[0]), isFalse);
    expect(r.remainingCandidates, 3);
    expect(r.guess(_items()[2]), isTrue);
  });

  test('次数用完即结束', () {
    final r = KitGuessRound(items: _items(), maxQuestions: 2, secretIndex: 0);
    r.guess(_items()[1]);
    r.guess(_items()[2]);
    expect(r.isOver, isTrue);
    expect(r.isWon, isFalse);
    expect(() => r.guess(_items()[3]), throwsStateError);
  });
}
