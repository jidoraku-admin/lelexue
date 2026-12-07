import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared/animation/animation.dart';
import 'package:shared/animation/asset_check.dart';

List<int> _json(Map<String, dynamic> m) => utf8.encode(jsonEncode(m));

void main() {
  final key = AnimationKey('chemistry.c1.beaker_fix');
  const path = 'chemistry/c1/beaker_fix.json';
  final good = <String, dynamic>{
    'fr': 30,
    'assets': [],
    'layers': [
      {'ty': 4},
    ],
  };

  List<AssetIssue> lottie(
    Map<String, dynamic> doc, {
    String p = path,
    bool shots = true,
  }) => checkLottie(
    key: key,
    relativePath: p,
    bytes: _json(doc),
    hasShotsFile: shots,
  );

  test('合规 Lottie 通过', () => expect(lottie(good), isEmpty));
  test('路径与键不符', () => expect(lottie(good, p: 'x/y.json').single.rule, '2.1'));
  test('帧率超限', () => expect(lottie({...good, 'fr': 60}).single.rule, '2.4'));
  test('含位图', () {
    final r = lottie({
      ...good,
      'assets': [
        {'p': 'data:image/png;base64,AAAA'},
      ],
    });
    expect(r.single.rule, '2.2');
  });
  test('含文字层', () {
    final r = lottie({
      ...good,
      'layers': [
        {'ty': 5},
      ],
    });
    expect(r.single.rule, '2.3');
  });
  test('含表达式', () {
    final r = lottie({
      ...good,
      'layers': [
        {
          'ty': 4,
          'ks': {
            'o': {'x': 'time*10', 'k': 1},
          },
        },
      ],
    });
    expect(r.single.rule, '2.3');
  });
  test('体积超限', () {
    final big = checkLottie(
      key: key,
      relativePath: path,
      bytes: List.filled(lottieMaxBytes + 1, 32),
      hasShotsFile: true,
    );
    expect(big.map((e) => e.rule), contains('2.4'));
  });
  test('缺镜头表', () => expect(lottie(good, shots: false).single.rule, '4'));
  test('非 JSON', () {
    final r = checkLottie(
      key: key,
      relativePath: path,
      bytes: [1, 2, 3],
      hasShotsFile: true,
    );
    expect(r.single.rule, '2');
  });

  test('Rive 文件头与体积', () {
    final k = AnimationKey('shared.guide.deng');
    expect(
      checkRive(
        key: k,
        relativePath: 'shared/guide/deng.riv',
        bytes: utf8.encode('RIVE....'),
        hasShotsFile: true,
      ),
      isEmpty,
    );
    final bad = checkRive(
      key: k,
      relativePath: 'shared/guide/deng.riv',
      bytes: [0, 1, 2, 3],
      hasShotsFile: true,
    );
    expect(bad.single.rule, '3');
  });

  test('simulation 只核对镜头表', () {
    final k = AnimationKey('physics.p1.pendulum');
    final r = checkAnimationAsset(
      key: k,
      kind: AnimationKind.simulation,
      relativePath: '',
      bytes: const [],
      hasShotsFile: false,
    );
    expect(r.single.rule, '4');
  });
}
