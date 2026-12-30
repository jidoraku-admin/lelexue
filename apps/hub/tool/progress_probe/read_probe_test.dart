// 旧进度验证·读取探针（只读，不属于常规测试，由 scripts/progress_probe/run.sh 调用）。
// 载入「旧版跑出来的进度快照」，再用当前代码读出：各科成长数据（已开始、待复习）与学科入口页文字。
// 同一份探针在旧、新两版代码里各跑一次，输出 JSON 逐项对比。只用自造数据。
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart' show MissingPluginException;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_hub/growth_wiring.dart';
import 'package:lelexue_hub/registry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/subject_code.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared/progress/persistent_progress_storage.dart';
import 'package:shared/progress/progress_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _RawStorage implements ProgressStorage {
  _RawStorage(this.data);
  final Map<String, String> data;
  final Set<String> reads = {};
  @override
  Future<String?> read(ProgressKey key) async {
    reads.add(key.value);
    return data[key.value];
  }
  @override
  Future<void> write(ProgressKey key, String value) async =>
      data[key.value] = value;
  @override
  Future<void> remove(ProgressKey key) async => data.remove(key.value);
}

const _wire = {
  SubjectCode.english: 'english',
  SubjectCode.math: 'math',
  SubjectCode.chinese: 'chinese',
  SubjectCode.physics: 'physics',
  SubjectCode.chemistry: 'chemistry',
};

void main() {
  final fixture = Platform.environment['PROBE_FIXTURE'];
  final out = Platform.environment['PROBE_OUT'];
  final readUser = Platform.environment['PROBE_USER'] ?? 's-hub-play';

  testWidgets('读出旧进度', (t) async {
    expect(fixture, isNotNull, reason: '需要 PROBE_FIXTURE');
    expect(out, isNotNull, reason: '需要 PROBE_OUT');
    final snap = jsonDecode(File(fixture!).readAsStringSync())
        as Map<String, dynamic>;
    final progress = {
      for (final e in (snap['progress'] as Map<String, dynamic>).entries)
        e.key: e.value as String,
    };
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({
      for (final e in (snap['prefs'] as Map<String, dynamic>).entries)
        e.key: e.value as Object,
    });
    final raw = _RawStorage(progress);
    ProgressStorageHolder.install(raw);
    addTearDown(ProgressStorageHolder.resetForTest);
    await t.binding.setSurfaceSize(const Size(900, 1400));
    addTearDown(() => t.binding.setSurfaceSize(null));

    final result = <String, dynamic>{};
    for (final entry in _wire.entries) {
      final r = <String, dynamic>{};
      // 1. 成长数据：已开始、待复习（首页卡片与「我的成长」读的就是这两项）。
      try {
        final loader = defaultGrowthLoaders[entry.key]!;
        final g = await t.runAsync(() => loader().timeout(const Duration(seconds: 20)));
        r['names'] = g!.names.length;
        r['total'] = g.total;
        r['due'] = await t.runAsync(() => g.dueCount(readUser));
        r['started'] = g.startedCount == null
            ? null
            : await t.runAsync(() => g.startedCount!(readUser));
      } catch (e) {
        r['growthError'] = '$e';
      }
      // 2. 学科入口页文字：已学课数、星星等都显示在这里。
      try {
        final module = findSubject(entry.value)!;
        final page = module.build(
          userId: UserId(readUser),
          stage: null,
          sessionToken: () => 'tok',
          onExit: () {},
        )!;
        await t.pumpWidget(MaterialApp(home: page));
        for (var i = 0; i < 6; i++) {
          await t.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 400)));
          await t.pump(const Duration(milliseconds: 300));
        }
        final texts = <String>[];
        for (final w in t.widgetList<Text>(find.byType(Text))) {
          final s = w.data ?? w.textSpan?.toPlainText();
          if (s != null && s.trim().isNotEmpty) texts.add(s.trim());
        }
        r['screenTexts'] = texts;
        await t.pumpWidget(const SizedBox());
      } on MissingPluginException {
        // 无原生插件，忽略。
      } catch (e) {
        r['screenError'] = '$e';
      }
      result[entry.key.name] = r;
    }
    // 3. 旧版写下的每个键，当前代码有没有去读（没读到就等于进度丢了）。
    result['_keysNeverRead'] = [
      for (final k in progress.keys)
        if (!raw.reads.contains(k)) k
    ];
    File(out!).writeAsStringSync(
        const JsonEncoder.withIndent(' ').convert(result));
  });
}
