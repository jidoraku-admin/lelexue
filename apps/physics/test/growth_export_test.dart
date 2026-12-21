import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/growth_export.dart';
import 'package:lelexue_physics/review/review_loader.dart';
import 'package:lelexue_physics/review/review_schedule_book.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';

class _Bundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    const json = '{"knowledgePoints":['
        '{"id":"a1","unit":"u1","name":"光的直线传播"},'
        '{"id":"a2","unit":"u1","name":"声音的音调"}]}';
    final b = Uint8List.fromList(utf8.encode(json));
    return ByteData.view(b.buffer);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final today = DateTime(2026, 12, 21);

  test('名称表与总数来自知识点表', () async {
    final e = PhysicsGrowthExport(bundle: _Bundle());
    expect(await e.names(), {'a1': '光的直线传播', 'a2': '声音的音调'});
    expect(await e.totalCount(), 2);
  });

  test('真实内容包：名称表非空且与总数一致', () async {
    final e = PhysicsGrowthExport(bundle: rootBundle);
    final n = await e.names();
    expect(n, isNotEmpty);
    expect(n.length, await e.totalCount());
  });

  test('无调度记录或无存储时待复习数为 0', () async {
    expect(await PhysicsGrowthExport(bundle: _Bundle()).dueCount('u'), 0);
    final e = PhysicsGrowthExport(
        bundle: _Bundle(), storage: InMemoryProgressStorage(), clock: () => today);
    expect(await e.dueCount('u'), 0);
    expect(await e.dueCount(' '), 0);
  });

  test('待复习数读本科调度簿，且按用户隔离', () async {
    final storage = InMemoryProgressStorage();
    final repo = ReviewBookRepository(storage, userId: UserId('u'));
    final book = PhysicsReviewBook()
      ..registerMastered('a1', today.subtract(const Duration(days: 30)))
      ..registerMastered('a2', today.subtract(const Duration(days: 30)));
    await repo.save(book);
    final e = PhysicsGrowthExport(
        bundle: _Bundle(), storage: storage, clock: () => today);
    expect(await e.dueCount('u'), 2);
    expect(await e.dueCount('other'), 0);
  });
}
