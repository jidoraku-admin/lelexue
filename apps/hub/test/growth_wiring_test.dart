import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_hub/growth_wiring.dart';
import 'package:shared/core/subject_code.dart';

SubjectGrowthData _data(Map<String, String> names, int total, int due) =>
    SubjectGrowthData(names: names, total: total, dueCount: (_) async => due);

void main() {
  test('各科导出组成名称表、总数与待复习数', () async {
    final w = await loadGrowthWiring(loaders: {
      SubjectCode.english: () async => _data({'e1': '问候'}, 3, 2),
      SubjectCode.math: () async => _data({'m1': '数一数'}, 5, 0),
    });
    expect(w.catalog.names[SubjectCode.english], {'e1': '问候'});
    expect(w.catalog.names[SubjectCode.math], {'m1': '数一数'});
    expect(
        w.catalog.totalOnline, {SubjectCode.english: 3, SubjectCode.math: 5});
    expect(await w.reviewDue.dueCounts('u1'),
        {SubjectCode.english: 2, SubjectCode.math: 0});
  });

  test('某科读取失败或超时只让该科缺席', () async {
    final w = await loadGrowthWiring(
      timeout: const Duration(milliseconds: 50),
      loaders: {
        SubjectCode.english: () async => _data({'e1': '问候'}, 3, 1),
        SubjectCode.math: () async => throw StateError('boom'),
        SubjectCode.chinese: () =>
            Future.delayed(const Duration(seconds: 2), () => _data({}, 1, 1)),
      },
    );
    expect(w.catalog.names.keys, [SubjectCode.english]);
    expect(w.catalog.totalOnline.keys, [SubjectCode.english]);
    expect(await w.reviewDue.dueCounts('u1'), {SubjectCode.english: 1});
  });

  test('待复习数读取失败的科不出现，名称为空或总数为 0 不注入', () async {
    final w = await loadGrowthWiring(loaders: {
      SubjectCode.physics: () async => SubjectGrowthData(
          names: const {},
          total: 0,
          dueCount: (_) async => throw StateError('x')),
    });
    expect(w.catalog.names, isEmpty);
    expect(w.catalog.totalOnline, isEmpty);
    expect(await w.reviewDue.dueCounts('u1'), isEmpty);
  });
}
