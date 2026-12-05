import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/star_rating.dart';

const _kp = 'english.g3.v1.u01.k001';
const _kp0 = 'english.g3.v1.u01.k000';
final _now = DateTime.utc(2026, 12, 5, 12);

List<StarAttempt> _n(
  StarCategory c,
  int right,
  int wrong, {
  bool hint = false,
  String kp = _kp,
}) => [
  for (var i = 0; i < right; i++)
    StarAttempt(
      knowledgePointId: kp,
      category: c,
      correct: true,
      hintUsed: hint,
    ),
  for (var i = 0; i < wrong; i++)
    StarAttempt(knowledgePointId: kp, category: c, correct: false),
];

int _lv(List<StarAttempt> a, {bool review = false}) =>
    starLevelFor(_kp, a, spacedReviewPassed: review);

void main() {
  test('1★：识别题 4/5 达标，3/5 不达标，不足 5 题不达标', () {
    expect(_lv(_n(StarCategory.recognize, 4, 1)), 1);
    expect(_lv(_n(StarCategory.recognize, 3, 2)), 0);
    expect(_lv(_n(StarCategory.recognize, 4, 0)), 0);
  });

  test('2★：需先有 1★，应用题 4/5 达标', () {
    final base = _n(StarCategory.recognize, 5, 0);
    expect(_lv([...base, ..._n(StarCategory.apply, 4, 1)]), 2);
    expect(_lv([...base, ..._n(StarCategory.apply, 3, 2)]), 1);
    expect(_lv(_n(StarCategory.apply, 5, 0)), 0);
  });

  test('用过提示的题不计入 2★，但 1★ 仍计入', () {
    expect(_lv(_n(StarCategory.recognize, 5, 0, hint: true)), 1);
    final apply = _n(StarCategory.apply, 5, 0, hint: true);
    expect(_lv([..._n(StarCategory.recognize, 5, 0), ...apply]), 1);
  });

  test('3★：迁移题达标且间隔复习通过；缺一不可', () {
    final upTo2 = [
      ..._n(StarCategory.recognize, 5, 0),
      ..._n(StarCategory.apply, 5, 0),
    ];
    final transfer = _n(StarCategory.transfer, 5, 0);
    expect(_lv([...upTo2, ...transfer], review: true), 3);
    expect(_lv([...upTo2, ...transfer]), 2);
    expect(_lv(upTo2, review: true), 2);
    final hinted = _n(StarCategory.transfer, 5, 0, hint: true);
    expect(_lv([...upTo2, ...hinted], review: true), 2);
  });

  test('只发布 2★，跳过已达到的', () {
    final a = [
      ..._n(StarCategory.recognize, 5, 0),
      ..._n(StarCategory.apply, 5, 0),
      ..._n(StarCategory.recognize, 5, 0, kp: _kp0),
      ..._n(StarCategory.apply, 5, 0, kp: _kp0),
    ];
    final found = evaluateStars(
      attempts: a,
      alreadyMastered: {'$_kp0#2'},
      spacedReviewPassedKps: const {},
      now: _now,
    );
    expect(found.map((e) => e.key), ['$_kp#2']);
    expect(found.single.achievedAt, _now);
  });

  test('放开发布范围后，一次跨级每级各一条', () {
    final a = [
      ..._n(StarCategory.recognize, 5, 0),
      ..._n(StarCategory.apply, 5, 0),
    ];
    final found = evaluateStars(
      attempts: a,
      alreadyMastered: const {},
      spacedReviewPassedKps: const {},
      now: _now,
      publishLevels: const {1, 2, 3},
    );
    expect(found.map((e) => e.level), [1, 2]);
  });
}
