import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/chemistry_guide.dart';

import 'guides_fixture.dart';

void main() {
  tearDown(() => ChemistryGuides.current = const ChemistryGuides([]));

  test('现册向导台词来自数据文件：通用向导全台词非空，第二单元有专属向导', () {
    useRealGuides();
    expect(guideOpeningLine, isNotEmpty);
    expect(guideWrongLine, isNotEmpty);
    expect(guideClearedLine, isNotEmpty);
    expect(guideSafetyLine, isNotEmpty);
    expect(guideMatchWrongLine, contains('不扣分'));
    expect(guideLevel2WrongLine, contains('新物质'));
    expect(unitGuideOpening(2), isNot(guideOpeningLine));
    expect(unitGuideCleared(2), isNot(guideClearedLine));
  });

  test('假版本向导数据：只换数据就换台词，没有专属向导的单元退回通用向导', () {
    ChemistryGuides.current = parseGuides('''
{"guides":[{"id":"g","name":"假向导","unit":null,"opening":"开A","wrong":"错A",
"cleared":"通A","safety":"安A","matchWrong":"配A","level2Wrong":"二A"}]}
''');
    expect(guideOpeningLine, '开A');
    expect(guideSafetyLine, '安A');
    expect(unitGuideOpening(5), '开A');
    expect(unitGuideCleared(5), '通A');
  });

  test('数据缺字段时报错', () {
    expect(
      () => parseGuides(
        '{"guides":[{"id":"g","name":"x","unit":null,"opening":"a","cleared":"b"}]}',
      ),
      throwsFormatException,
    );
    expect(() => parseGuides('{}'), throwsFormatException);
  });
}
