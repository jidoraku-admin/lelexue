import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/word_chain_rule.dart';
import 'package:shared/game_kit/engines.dart';
import 'package:shared/game_kit/game_kit.dart';

const _start = WordCard(id: 'w1', word: '招呼', key: '招');
const _a = WordCard(id: 'w2', word: '招手', key: '招');
const _b = WordCard(id: 'w3', word: '热闹', key: '热');

void _noop(GameAnswer a) {}

void main() {
  test('接龙字相同可相接，且须是不同词语', () {
    expect(canLink(_start, _a), isTrue);
    expect(canLink(_start, _b), isFalse);
    expect(canLink(_start, _start), isFalse);
  });

  test('词语牌校验', () {
    expect(validateWordCard(_start), isNull);
    expect(
      validateWordCard(const WordCard(id: 'x', word: '招呼', key: '热')),
      isNotNull,
    );
    expect(
      validateWordCard(const WordCard(id: 'x', word: 'ab', key: 'a')),
      isNotNull,
    );
    expect(
      validateWordCard(const WordCard(id: 'x', word: '招', key: '招')),
      isNotNull,
    );
    expect(
      validateWordCard(const WordCard(id: 'x', word: '招呼', key: '招呼')),
      isNotNull,
    );
  });

  test('出牌：接得上成功，接不上失败，并上报结果', () {
    final results = <String, bool>{};
    final cfg = buildWordChainConfig(
      start: _start,
      hand: const [_b, _a],
      onAnswer: (a) => results[a.itemId] = a.correct,
    );
    final e = CardPlayEngine()..start(cfg);
    expect(e.play(0), isFalse);
    expect(e.play(1), isTrue);
    expect(e.topCard.item.prompt, '招手');
    expect(results, {'w3': false, 'w2': true});
  });

  test('无解、重复、不合规的出题被拒绝', () {
    expect(
      () => buildWordChainConfig(
        start: _start,
        hand: const [_b],
        onAnswer: _noop,
      ),
      throwsArgumentError,
    );
    expect(
      () => buildWordChainConfig(
        start: _start,
        hand: const [_a, _a],
        onAnswer: _noop,
      ),
      throwsArgumentError,
    );
    expect(
      () => buildWordChainConfig(
        start: _start,
        hand: const [
          WordCard(id: 'z', word: '招牌', key: '热'),
          _a,
        ],
        onAnswer: _noop,
      ),
      throwsArgumentError,
    );
  });
}
