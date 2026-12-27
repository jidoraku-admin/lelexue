import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/gate_round.dart';
import 'package:lelexue_english/domain/judge_listen_choose.dart'
    show JudgeVerdict;

GateDoor _door(String id) => GateDoor(
  id: id,
  word: 'cat',
  pattern: "It's a ___.",
  keys: ["It's a cat.", "It's a dog.", "It's an cat."],
);

void main() {
  test('最多取守卫数扇门，钥匙洗牌后仍含正确钥匙', () {
    final r = GateRound([for (var i = 1; i <= 5; i++) _door('$i')]);
    expect(r.doors.map((d) => d.id), ['1', '2', '3']);
    expect(r.passNeeded, 2);
    expect(r.keys.toSet(), _door('x').keys.toSet());
  });

  test('选对钥匙开门，next 前进；全部开门机关门打开', () {
    final r = GateRound([_door('1'), _door('2'), _door('3')]);
    for (var i = 0; i < 3; i++) {
      expect(r.pick("It's a cat."), JudgeVerdict.correct);
      expect(r.doorDone, isTrue);
      r.next();
    }
    expect(r.finished, isTrue);
    expect(r.gateOpen, isTrue);
    expect(r.firstTryCount, 3);
  });

  test('选错一把作废，再点同一把不消耗次数；错两次被拦下', () {
    final r = GateRound([_door('1'), _door('2')], guards: 2);
    expect(r.pick("It's a dog."), JudgeVerdict.wrong);
    expect(r.spentKeys, contains("It's a dog."));
    expect(r.pick("It's a dog."), JudgeVerdict.invalid);
    expect(r.doorDone, isFalse);
    expect(r.pick("It's an cat."), JudgeVerdict.wrong);
    expect(r.states.first, GateGuardState.blocked);
    expect(r.doorDone, isTrue);
    expect(r.pick("It's a cat."), JudgeVerdict.invalid);
    r.next();
    expect(r.currentIndex, 1);
  });

  test('EN-T-598：错一次再对的门放行但不算一次开门', () {
    final r = GateRound([_door('1'), _door('2'), _door('3')]);
    r.pick("It's a cat.");
    r.next();
    r.pick("It's a dog.");
    expect(r.pick("It's a cat."), JudgeVerdict.correct);
    r.next();
    r.pick("It's a cat.");
    r.next();
    expect(r.passedCount, 3);
    expect(r.firstTryCount, 2);
  });

  test('通过数不足门不开；空数据不开', () {
    final r = GateRound([_door('1'), _door('2')], guards: 2);
    r.pick("It's a cat.");
    r.next();
    r.pick("It's a dog.");
    r.pick("It's an cat.");
    r.next();
    expect(r.finished, isTrue);
    expect(r.passedCount, 1);
    expect(r.passNeeded, 2);
    expect(r.gateOpen, isFalse);
    expect(GateRound(const []).gateOpen, isFalse);
    expect(GateRound(const []).pick('x'), JudgeVerdict.invalid);
  });
}
