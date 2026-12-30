import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// PH-IN-105：题目核对修复防回归（第 1–3 章，先修项）。
void main() {
  const dir = 'assets/pep/g8a/data';

  test('P2 上半段、下半段路程相等，且与全程自洽', () {
    final doc =
        jsonDecode(File('$dir/ch01-p2-speed.json').readAsStringSync()) as Map;
    final items = doc['items'] as List;
    Map p(String n) =>
        items.firstWhere(
              (e) => (e as Map)['id'].toString().endsWith(n),
            )['params']
            as Map;
    final total = p('i202'), up = p('i203'), down = p('i204');
    expect(up['distanceM'], down['distanceM']);
    expect(
      (up['distanceM'] as num) * 2,
      closeTo(total['distanceM'] as num, 1e-9),
    );
    expect((up['timeS'] as num) + (down['timeS'] as num), total['timeS']);
  });

  test('K6-S3 上下半段等长', () {
    final s = File('$dir/concept-ch01-k.json').readAsStringSync();
    expect(s.contains('上半段 0.80 m、3.2 s → 0.25 m/s；下半段 0.80 m、0.8 s'), isTrue);
    expect(s.contains('上半段 0.60 m、3.0 s'), isFalse);
  });

  test('分贝上限题不再用「不要超过」（避免第二个也对）', () {
    for (final f in ['ch02-review.json', 'ch02-sound-application.json']) {
      final s = File('$dir/$f').readAsStringSync();
      expect(s.contains('一般不要超过多少分贝'), isFalse, reason: f);
      expect(s.contains('最好不要超过多少分贝'), isFalse, reason: f);
      expect(s.contains('一般应不超过哪个等级'), isFalse, reason: f);
    }
  });

  test('第二轮：秒表只教用法不教读盘；不出现「瞬间速度」；题号引用有效', () {
    final app = File('$dir/ch01_application.json').readAsStringSync();
    expect(app.contains('小表盘'), isFalse);
    expect(app.contains('归零'), isFalse);
    expect(app.contains('瞬间速度'), isFalse);
    expect(
      File('$dir/ch01-review.json').readAsStringSync().contains('瞬间速度'),
      isFalse,
    );
    expect(
      File('$dir/concept-ch01-k.json').readAsStringSync().contains('同时开始、同时停止'),
      isFalse,
    );
    final kp =
        jsonDecode(File('tool/kp_questions.json').readAsStringSync()) as Map;
    final pts = (kp['points'] as Map).cast<String, List>();
    expect(pts['1.1.6']!.length, greaterThanOrEqualTo(3));
    final ref = RegExp(r'^ch01-application#(\d+)$');
    for (final v in pts.values) {
      for (final id in v) {
        final m = ref.firstMatch('$id');
        if (m != null) {
          expect(int.parse(m.group(1)!), inInclusiveRange(1, 54));
        }
      }
    }
  });

  test('第四轮：教材未讲的偏折大小、沙漠海市蜃楼、太空望远镜波段不再出现', () {
    const g = 'assets/pep/g8a';
    final script = File('$g/explain/explain_scripts.json').readAsStringSync();
    expect(script.contains('红光偏得最少'), isFalse);
    expect(script.contains('红偏折最小'), isFalse);
    expect(
      File('$g/learn/ch04.json').readAsStringSync().contains('沙漠'),
      isFalse,
    );
    expect(
      File('$dir/ch05-review.json').readAsStringSync().contains('被大气挡住的波段'),
      isFalse,
    );
  });

  test('第五轮：望远镜零件表没有焦距 5 厘米件，倍率不超过 3 倍', () {
    final doc = jsonDecode(
      File('$dir/ch05-workshop-telescope.json').readAsStringSync(),
    ) as Map;
    final focals = [
      for (final p in doc['parts'] as List)
        if ((p as Map)['kind'] == 'convex') (p['focal'] as num).toInt(),
    ];
    expect(focals.contains(5), isFalse);
    final maxF = focals.reduce((a, b) => a > b ? a : b);
    final minF = focals.reduce((a, b) => a < b ? a : b);
    expect(maxF / minF, lessThanOrEqualTo(3));
  });

  test('第六轮：折射数据不含折射率字段（教材不涉及）', () {
    final t = File('$dir/ch04-observation-refraction.json').readAsStringSync();
    expect(t.contains('"indices"'), isFalse);
    expect(t.contains('折射率'), isFalse);
  });

  test('第七轮：文案类确认错已改（报告 §2 #3、#11–#21）', () {
    String r(String f) => File('$dir/$f').readAsStringSync();
    expect(r('ch02-review.json').contains('同一音叉发出的两个声音'), isFalse);
    final app = r('ch01_application.json');
    expect(app.contains('哪两样'), isFalse);
    expect(app.contains('按停表'), isFalse);
    expect(app.contains('看回声故事'), isFalse);
    expect(app.contains('以谁为标准在看'), isFalse);
    for (final f in [
      'ch03-temperature-concept.json',
      'ch03-thermometer-reading.json',
      'ch03-sublimation-concept.json',
    ]) {
      final t = r(f);
      expect(t.contains('看回声故事'), isFalse, reason: f);
      expect(RegExp(r'[ "]-\d+ ℃').hasMatch(t), isFalse, reason: f);
    }
    expect(r('ch03-boss.json').contains('立即停止沸腾'), isFalse);
    final echo = File('lib/learn/learn_sim_echo.dart').readAsStringSync();
    expect(echo.contains('[5, 10, 20, 34, 68]'), isTrue);
  });
}
