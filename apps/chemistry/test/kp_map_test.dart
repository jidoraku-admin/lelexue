// C-IN-41 CI 校验：知识点清单结构、教材不存在的实验号、source 引用编号；
// C-IN-60（部分）：缺口上限收为 0，每点 product.learn 与 product.quiz 必须为 true。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// 缺口上限：原 193 点已补齐；2026-12-30 教材复核新增 11 点（KP-194~204）
/// 产品暂无对应内容，标 gap:true 如实记缺，上限固定为 11，只许减少。
const int _gapCeiling = 11;

/// content_ids 缺口上限（每点应≥1学＋≥2题）：已补齐（C-IN-63），固定为 0。
const int _contentGapCeiling = 0;

/// 宽词（不能当点专属 kw），与 scripts/chemistry/check_kp_map.py 的 WIDE 一致。
const Set<String> _wideKw = {
  '洗',
  '加热',
  '性质',
  '用途',
  '化学',
  '物质',
  '氧气',
  '二氧化碳',
  '氢气',
  '实验',
  '变化',
  '反应',
  '水',
  '气体',
  '检验',
  '木条',
};

String _qText(Map<String, dynamic> q) =>
    '${q['prompt']}${(q['options'] as List).join()}${q['explanation'] ?? ''}';

void main() {
  final kpFile = File('../../docs/data/chemistry-g9a-kp-map.json');
  final kp = jsonDecode(kpFile.readAsStringSync()) as Map<String, dynamic>;
  final lessons = (kp['lessons'] as List).cast<Map<String, dynamic>>();
  final kps = <Map<String, dynamic>>[];
  for (final l in lessons) {
    kps.addAll((l['kps'] as List).cast<Map<String, dynamic>>());
  }

  test('kp id 唯一且 kp_count 一致', () {
    final ids = kps.map((k) => k['id']).toSet();
    expect(ids.length, kps.length);
    expect(kp['kp_count'], kps.length);
  });

  test('product.learn 与 product.quiz 非 true 的点，必须且仅限标 gap:true 的点', () {
    final gapIds = <String>[];
    for (final k in kps) {
      final p = k['product'] as Map<String, dynamic>;
      final ok = p['learn'] == true && p['quiz'] == true;
      expect(ok || k['gap'] == true, isTrue, reason: '${k['id']} 缺口未标 gap');
      if (k['gap'] == true) {
        expect(ok, isFalse, reason: '${k['id']} 标了 gap 但已有内容，请去掉 gap');
        gapIds.add(k['id'] as String);
      }
    }
    expect(gapIds.length, lessThanOrEqualTo(_gapCeiling));
  });

  test('content_ids 引用的学页与题真实存在；缺口不超过上限', () {
    final qIds = <String>{};
    final qInfo = <String, String>{}; // 题 id -> 题干＋选项＋解析
    final lq = jsonDecode(
      File('assets/rj/g9a/data/chemistry_lesson_questions.json')
          .readAsStringSync(),
    ) as Map<String, dynamic>;
    for (final q in lq['questions'] as List) {
      final m = q as Map<String, dynamic>;
      qIds.add(m['id'] as String);
      qInfo[m['id'] as String] = _qText(m);
    }
    for (final f in Directory('assets/rj/g9a/data').listSync()) {
      if (f is File && f.path.contains('_questions.json')) {
        final j = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
        for (final s in (j['sets'] as List? ?? const [])) {
          for (final q in (s as Map<String, dynamic>)['questions'] as List) {
            final m = q as Map<String, dynamic>;
            qIds.add(m['id'] as String);
            qInfo[m['id'] as String] = _qText(m);
          }
        }
      }
    }
    final screens = <String, int>{};
    final screenType = <String, String>{}; // 键 -> 屏类型
    final screenText = <String, String>{}; // 键 -> 文本（含小检查题干与选项）
    for (final f in Directory('assets/rj/g9a/learn').listSync()) {
      if (f is File && RegExp(r'unit0\d\.json$').hasMatch(f.path)) {
        final j = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
        for (final l in j['lessons'] as List) {
          final m = l as Map<String, dynamic>;
          screens[(m['lessonId'] as String).replaceFirst(
                'chemistry.g9.v1.',
                '',
              )] =
              (m['screens'] as List).length;
          final lid = (m['lessonId'] as String).replaceFirst(
            'chemistry.g9.v1.',
            '',
          );
          final sc = m['screens'] as List;
          for (var i = 0; i < sc.length; i++) {
            final s = sc[i] as Map<String, dynamic>;
            final chk = s['check'] as Map<String, dynamic>?;
            screenType['$lid#$i'] = s['type'] as String;
            screenText['$lid#$i'] =
                '${s['text'] ?? ''}${chk?['stem'] ?? ''}'
                '${(chk?['options'] as List? ?? const []).join()}';
          }
        }
      }
    }
    var gaps = 0;
    for (final k in kps) {
      if (k['gap'] == true) continue; // 新增缺口点：产品无内容，见上一条测试
      final ids = (k['content_ids'] as List).cast<String>();
      var learn = 0, quiz = 0, learnHit = 0, quizHit = 0;
      final kw = (k['kw'] as List? ?? const []).cast<String>();
      bool hit(String t) => kw.any(t.contains);
      for (final id in ids) {
        if (id.startsWith('quiz:')) {
          expect(
            qIds.contains(id.substring(5)),
            isTrue,
            reason: '${k['id']} $id',
          );
          quiz++;
          if (hit(qInfo[id.substring(5)] ?? '')) quizHit++;
        } else if (id.startsWith('learn:')) {
          final parts = id.substring(6).split('#');
          final n = screens[parts[0]];
          expect(
            n != null && int.parse(parts[1]) < n,
            isTrue,
            reason: '${k['id']} $id',
          );
          // 只有 card/check/labdemo 计学；keypoints/phenomenon 不计
          final counts = const {
            'card',
            'check',
            'labdemo',
          }.contains(screenType[id.substring(6)]);
          // C-IN-70：全部 193 点的学引用都须是 card/check/labdemo
          expect(
            counts,
            isTrue,
            reason: '${k['id']} $id 不是 card/check/labdemo',
          );
          if (counts) {
            learn++;
            if (hit(screenText[id.substring(6)] ?? '')) learnHit++;
          }
        }
      }
      // C-IN-70：全部点须有点专属 kw（不用宽词），学引用含 kw、题引用至少 2 道含 kw
      expect(kw, isNotEmpty, reason: '${k['id']} 缺 kw');
      for (final w in kw) {
        expect(
          _wideKw.contains(w) || (w.length < 2 && !'↑↓'.contains(w)),
          isFalse,
          reason: '${k['id']} kw「$w」是宽词',
        );
      }
      expect(learnHit, greaterThanOrEqualTo(1), reason: '${k['id']} 学引用无关键词');
      expect(quizHit, greaterThanOrEqualTo(2), reason: '${k['id']} 题引用关键词不足 2');
      if (learn < 1 || quiz < 2) gaps++;
    }
    expect(gaps, lessThanOrEqualTo(_contentGapCeiling));
  });

  final exps = (kp['experiments'] as List)
      .map((e) => (e as Map<String, dynamic>)['name'] as String)
      .toSet();

  test('清单不含教材没有的实验号 2-6/3-4/7-6', () {
    for (final bad in ['实验2-6', '实验3-4', '实验7-6']) {
      expect(exps.contains(bad), isFalse, reason: bad);
    }
  });

  test('玩法与题的 source 只引用教材存在的实验编号', () {
    final pat = RegExp(r'实验活动\s?\d|实验\s?\d-\d');
    final errors = <String>[];
    void walk(Object? o, String f) {
      if (o is Map) {
        o.forEach((k, v) {
          if (k == 'source' && v is String) {
            for (final m in pat.allMatches(v)) {
              final s = m.group(0)!.replaceAll(' ', '');
              if (!exps.contains(s)) errors.add('$f source 引用教材没有的 $s');
            }
          }
          walk(v, f);
        });
      } else if (o is List) {
        for (final x in o) {
          walk(x, f);
        }
      }
    }

    for (final e in Directory('assets/rj/g9a').listSync(recursive: true)) {
      if (e is File && e.path.endsWith('.json')) {
        walk(jsonDecode(e.readAsStringSync()), e.path);
      }
    }
    expect(errors, isEmpty);
  });
}
