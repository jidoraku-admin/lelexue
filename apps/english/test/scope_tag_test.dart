import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/scope_tag.dart';

void main() {
  const tagger = ScopeTagger();

  test('目标、复习、拓展三级与各自的用途', () {
    final tags = tagger.tag(
      currentUnit: ['hello', 'Miss'],
      earlierUnits: ['hi'],
      extras: ['teacher'],
      curriculumLevels: {'hello': '二级'},
    );
    expect(tags.map((t) => t.level), [
      ScopeLevel.target,
      ScopeLevel.target,
      ScopeLevel.reviewed,
      ScopeLevel.extension,
    ]);
    final target = tags[0], reviewed = tags[2], ext = tags[3];
    expect(target.inAcceptance && target.countsToCoverage, isTrue);
    expect(reviewed.inReview && !reviewed.inAcceptance, isTrue);
    expect(ext.inPractice || ext.inReview || ext.affectsStars, isFalse);
    expect(target.curriculumLevel, '二级');
  });

  test('重复项目：目标优先，忽略大小写', () {
    final tags = tagger.tag(
      currentUnit: ['Hello'],
      earlierUnits: ['hello', 'bye'],
      extras: ['BYE'],
    );
    expect(tags.length, 2);
    expect(tags[0].level, ScopeLevel.target);
    expect(tags[1].level, ScopeLevel.reviewed);
  });

  test('列出缺课标级别的项目', () {
    final tags = tagger.tag(
      currentUnit: ['a', 'b'],
      earlierUnits: [],
      curriculumLevels: {'a': '一级'},
    );
    expect(tagger.missingCurriculumLevel(tags), ['b']);
  });
}
