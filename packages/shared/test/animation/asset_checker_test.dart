import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared/animation/animation.dart';
import 'package:shared/animation/asset_checker.dart';

List<int> _j(Map<String, dynamic> m) => utf8.encode(jsonEncode(m));

Map<String, dynamic> _ok() => <String, dynamic>{
      'fr': 30,
      'ip': 0,
      'op': 60,
      'w': 512,
      'h': 512,
      'assets': <dynamic>[],
      'layers': <dynamic>[
        <String, dynamic>{'ty': 4}
      ],
    };

void main() {
  test('合规 Lottie 通过', () {
    expect(checkLottie('chemistry/c1/beaker_fix.json', _j(_ok())), isEmpty);
  });

  test('逐条拦截：帧率、位图、表达式、文字层、字体、体积、文件名', () {
    expect(checkLottie('a/b.json', _j(_ok()..['fr'] = 60)), isNotEmpty);
    expect(
        checkLottie(
            'a/b.json',
            _j(_ok()
              ..['assets'] = [
                {'p': 'data:image/png;base64,xx'}
              ])),
        contains('含内嵌位图（须转矢量）'));
    expect(
        checkLottie(
            'a/b.json',
            _j(_ok()
              ..['layers'] = [
                {
                  'ty': 4,
                  'ks': {'x': 'time*2'}
                }
              ])),
        contains('含表达式'));
    expect(
        checkLottie(
            'a/b.json',
            _j(_ok()
              ..['layers'] = [
                {'ty': 5}
              ])),
        isNotEmpty);
    expect(
        checkLottie(
            'a/b.json',
            _j(_ok()
              ..['fonts'] = {
                'list': [
                  {'fName': 'x'}
                ]
              })),
        contains('含外部字体'));
    expect(
        checkLottie('a/b.json', List.filled(150 * 1024 + 1, 32)), isNotEmpty);
    expect(checkLottie('a/Beaker-Fix.json', _j(_ok())), isNotEmpty);
    expect(checkLottie('a/b.json', utf8.encode('{bad')), contains('不是合法的 json'));
  });

  test('Rive：魔数与体积', () {
    expect(checkRive('guide/idle.riv', [...'RIVE'.codeUnits, 1, 2]), isEmpty);
    expect(checkRive('guide/idle.riv', [1, 2, 3, 4]), isNotEmpty);
    expect(
        checkRive('guide/idle.riv',
            [...'RIVE'.codeUnits, ...List.filled(200 * 1024, 0)]),
        isNotEmpty);
  });

  test('注册项路径与镜头表须与资源键一致', () {
    final k = AnimationKey('chemistry.c1.beaker_fix');
    expect(assetPathForKey(k, AnimationKind.oneShot),
        'chemistry/c1/beaker_fix.json');
    expect(
        checkRegistration(k, AnimationKind.oneShot,
            'chemistry/c1/beaker_fix.json', 'chemistry/c1/beaker_fix.shots.md'),
        isEmpty);
    expect(checkRegistration(k, AnimationKind.oneShot, 'x.json', 'x.md'),
        hasLength(2));
    expect(checkRegistration(k, AnimationKind.simulation, '', ''), isEmpty);
  });

  test('来源记录：authored_by 与素材清单', () {
    const md = '`authored_by` = `ai`\n| cat-01.webp | EN-1 |';
    expect(checkSourcesRecord(md, ['english/cat-01.webp']), isEmpty);
    expect(checkSourcesRecord(md, ['dog.webp']), hasLength(1));
    expect(checkSourcesRecord('| cat-01.webp |', ['cat-01.webp']), hasLength(1));
  });

  test('静态图：svg/webp、命名、体积、头部', () {
    final webp = [...'RIFF'.codeUnits, 0, 0, 0, 0, ...'WEBP'.codeUnits];
    expect(checkStaticImage('english/u1/cat-01.webp', webp), isEmpty);
    expect(checkStaticImage('english/u1/cat-01.svg', utf8.encode('<svg/>')),
        isEmpty);
    expect(checkStaticImage('a/Cat 1.png', webp), isNotEmpty);
    expect(checkStaticImage('a/cat.webp', List.filled(150 * 1024 + 1, 0)),
        hasLength(2));
    expect(checkStaticImage('a/cat.svg', utf8.encode('hi')), isNotEmpty);
  });

  test('整包核对：分派、来源记录与未知类型', () {
    final webp = [...'RIFF'.codeUnits, 0, 0, 0, 0, ...'WEBP'.codeUnits];
    final ok = <String, List<int>>{
      'english/cat-01.webp': webp,
      'english/SOURCES.md': utf8.encode('`authored_by` = `ai`\n| cat-01.webp |'),
    };
    expect(checkDeliveryPackage(ok), isEmpty);
    expect(checkDeliveryPackage({'english/cat-01.webp': webp}).keys,
        ['SOURCES.md']);
    final r = checkDeliveryPackage({
      ...ok,
      'english/Dog.webp': webp,
      'english/a.mp3': [1],
    });
    expect(r.keys, containsAll(['english/Dog.webp', 'english/a.mp3']));
    expect(r.containsKey('english/cat-01.webp'), isFalse);
  });
}
