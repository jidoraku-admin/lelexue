import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/minor_mode.dart';

void main() {
  test('成人：无限制', () {
    final s = MinorState.fromJson({
      'minor': false,
      'source': 'adult',
      'restrictions': ['no_social'],
    });
    final p = MinorModePolicy(s);
    expect(p.active, isFalse);
    expect(p.isAllowed(GatedFeature.social), isTrue);
    expect(p.nightQuietEnforced, isFalse);
  });

  test('未成年人：社交与消费关闭，夜间静默与时长生效', () {
    final s = MinorState.fromJson({
      'minor': true,
      'source': 'birthYear',
      'restrictions': [
        'no_social',
        'no_purchase',
        'push_night_quiet',
        'playtime_limit',
      ],
    });
    final p = MinorModePolicy(s);
    expect(p.active, isTrue);
    expect(p.isAllowed(GatedFeature.social), isFalse);
    expect(p.isAllowed(GatedFeature.purchase), isFalse);
    expect(p.nightQuietEnforced, isTrue);
    expect(p.playtimeLimitEnforced, isTrue);
  });

  test('畸形响应按未成年人处理', () {
    for (final bad in [
      null,
      'x',
      <String, Object?>{},
      {'minor': 'yes'},
    ]) {
      final p = MinorModePolicy(MinorState.fromJson(bad));
      expect(p.active, isTrue);
      expect(p.isAllowed(GatedFeature.purchase), isFalse);
    }
  });

  test('读取失败按未成年人处理', () async {
    final s = await loadMinorState((_) async => throw Exception('net'), 'u1');
    expect(s.minor, isTrue);
    expect(MinorModePolicy(s).nightQuietEnforced, isTrue);
  });

  test('读取成功原样采用', () async {
    String? asked;
    final s = await loadMinorState((id) async {
      asked = id;
      return {'minor': false, 'source': 'adult', 'restrictions': []};
    }, 'u9');
    expect(asked, 'u9');
    expect(s.minor, isFalse);
  });
}
