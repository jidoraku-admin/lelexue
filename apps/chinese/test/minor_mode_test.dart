import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/minor_mode.dart';

void main() {
  test('成人：无限制、无提示', () {
    final p = MinorModePolicy(
      MinorState.fromJson({
        'minor': false,
        'source': 'adult',
        'restrictions': ['no_social'],
      }),
    );
    expect(p.active, isFalse);
    expect(p.isAllowed(GatedFeature.social), isTrue);
    expect(p.nightQuietEnforced, isFalse);
    expect(p.noticeText, isNull);
  });

  test('未成年人：限制生效并给出提示', () {
    final p = MinorModePolicy(
      MinorState.fromJson({
        'minor': true,
        'source': 'birthYear',
        'restrictions': [
          'no_social',
          'no_purchase',
          'push_night_quiet',
          'playtime_limit',
        ],
      }),
    );
    expect(p.active, isTrue);
    expect(p.isAllowed(GatedFeature.social), isFalse);
    expect(p.isAllowed(GatedFeature.purchase), isFalse);
    expect(p.nightQuietEnforced, isTrue);
    expect(p.playtimeLimitEnforced, isTrue);
    expect(p.noticeText, contains('未成年人模式'));
    expect(p.noticeText, contains('不开放消费'));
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
      expect(p.nightQuietEnforced, isTrue);
    }
  });

  test('读取失败按未成年人处理', () async {
    final s = await loadMinorState((_) async => throw Exception('net'), 'u1');
    expect(s.minor, isTrue);
    expect(s.restrictionCodes.length, MinorRestriction.values.length);
  });

  test('读取成功返回服务端状态', () async {
    final s = await loadMinorState(
      (_) async => {'minor': false, 'source': 'adult'},
      'u1',
    );
    expect(s.minor, isFalse);
  });
}
