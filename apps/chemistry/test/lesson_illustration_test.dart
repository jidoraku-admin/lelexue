import 'dart:io';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/learn/learn_data.dart';

const _noIll =
    '{"source":"s","authored_by":"ai","lessons":[{"lessonId":"chemistry.g9.v1.u01.l1","screens":[{"type":"card","text":"t"}]}]}';
const _badIll =
    '{"source":"s","authored_by":"ai","lessons":[{"lessonId":"chemistry.g9.v1.u01.l1","illustration":3,"screens":[{"type":"card","text":"t"}]}]}';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('每课都有配图，文件存在、是 SVG', () async {
    final lib = await loadLearnLibrary(rootBundle);
    expect(lib.length, 28);
    for (final l in lib.values) {
      expect(l.illustration, isNotNull, reason: '${l.shortId} 缺配图');
      final text = await rootBundle.loadString(l.illustrationAssetPath);
      expect(text, contains('<svg'), reason: l.illustrationAssetPath);
    }
  });

  test('缺图回退学科主插画', () async {
    final l = parseLearnUnit(_noIll).values.single;
    expect(
      l.illustrationAssetPath,
      endsWith(chemistryLessonFallbackIllustration),
    );
    expect(
      await rootBundle.loadString(l.illustrationAssetPath),
      contains('<svg'),
    );
  });

  test('illustration 类型不对时报错', () {
    expect(() => parseLearnUnit(_badIll), throwsFormatException);
  });

  test('配图 SVG 无外链', () {
    final files = Directory('assets/rj/g9a/images/lessons')
        .listSync()
        .whereType<File>();
    expect(files.length, 28);
    for (final f in files) {
      expect(f.readAsStringSync(), isNot(contains('href')), reason: f.path);
    }
  });
}
