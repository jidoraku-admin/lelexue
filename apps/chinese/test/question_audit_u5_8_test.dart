import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// CH-165：题目核对「确认错误」修复防回归（依据 docs/planning/question-audit-2026-12-25）。
/// 每题恰有一个正确选项，且填入答案后整句固定。
void main() {
  Map<String, dynamic> find(int u, String id) {
    final d = jsonDecode(
      File('assets/tongbian/g3a/chinese-unit$u.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    Map<String, dynamic>? hit;
    void walk(Object? o) {
      if (o is Map<String, dynamic>) {
        if (o['id'] == id && o.containsKey('options')) hit = o;
        o.values.forEach(walk);
      } else if (o is List) {
        o.forEach(walk);
      }
    }

    walk(d);
    return hit!;
  }

  const fixed = <(int, String, String)>[
    (5, 'tr22', '大家齐心协力，一起使劲，终于把大石头推开了。'),
    (6, 'sfx31', '冬天到了，小熊躲进洞里冬眠。'),
    (6, 'tr9', '傍晚的湖面很美，四周的景物倒映在水里。'),
    (6, 'tr17', '做蛋糕的原料有面粉、鸡蛋和糖。'),
    (6, 'tr29', '这种药的效果很明显，病人好得很快。'),
    (7, 'tr9', '他太专心了，甚至连饭也忘了吃。'),
    (7, 'tr18', '我们要充分利用课余时间读书。'),
    (8, 'tr1', '他不小心跌倒了，膝盖破了皮。'),
    (8, 'tr26', '坐了一夜的船，我们终于回到了陆地上。'),
    (6, 'tr33', '窗外刮起了大风，树枝乱晃。'),
    (5, 'sf9', '爸爸拿着鱼竿坐在河边钓鱼，半天也没动。'),
    (8, 'sfw25_12', '战斗结束后，卫生员忙着给伤员包扎伤口。'),
    (8, 'sfw25_13', '第一位客人已经到了，过了一会儿又来了几位，客人们陆续到达。'),
    (6, 'sfx7', '他站在悬崖边，不敢往下看。'),
    (7, 'sfx12', '手机没电了，快去充电。'),
    (8, 'sfx32', '奶奶在灶台边烧火做饭，台上放着一口大锅。'),
    (5, 'tr23', '他向同学借了钱，到现在还欠着没还。'),
    (5, 'tr20', '小弟弟在沙滩上玩耍，一点儿也不累。'),
    (5, 'sfx9', '小猫在院子里玩耍，一会儿追蝴蝶，一会儿扑毛线团。'),
    (8, 'tr10', '爷爷每天早晨手持拐杖去公园散步。'),
    (8, 'sfw25_2', '病人被抬上了手术台，无影灯一下子亮了。'),
    (7, 'tr12', '这个故事好看，那个故事亦好看。'),
    (7, 'sfx15', '草丛里传来唧哩哩的虫鸣声。'),
    (7, 'sfx20', '蚂蚁打仗时，那勇敢忠贞的精神真叫人敬佩。'),
    (8, 'sfx8', '这次考试我只差一分就满分了。'),
    (8, 'tr17', '他的基础还差一点，要加倍努力。'),
  ];

  for (final (u, id, full) in fixed) {
    test('unit$u $id 恰有一个正确选项且整句成立', () {
      final q = find(u, id);
      final opts = (q['options'] as List).cast<String>();
      expect(opts.toSet().length, opts.length);
      final ans = opts[q['answerIndex'] as int];
      expect(
        (q['sentence'] as String)
            .replaceFirst('___', ans)
            .replaceFirst('选出正确的字：', ''),
        full,
      );
    });
  }

  test('歧义题的选项已替换', () {
    List<String> opts(int u, String id) =>
        (find(u, id)['options'] as List).cast<String>();
    expect(opts(6, 'tr19').toSet(), {'灰', '恢', '挥'});
    expect(opts(6, 'sfw161').toSet(), {'严严实实', '各种各样', '苍翠'});
    expect(opts(6, 'sfw160').toSet(), {'显得', '各种各样', '密密层层'});
    expect(opts(6, 'sfw162').toSet(), {'起来', '视线', '花坛'});
    expect(opts(5, 'sfw103').toSet(), {'外祖父', '羽毛', '翠鸟'});
    expect(opts(5, 'sfw128').toSet(), {'钓鱼', '盛开', '草地'});
    expect(opts(8, 'sfw24_9').toSet(), {'考试', '平均', '国家'});
    expect(opts(8, 'sfw25_37').toSet(), {'目瞪口呆', '眼眶', '连续'});
    expect(opts(8, 'sfw25_36').toSet(), {'眼眶', '额头', '膝盖'});
  });

  test('学页字卡读音与组词一致（2.4）', () {
    Map<String, dynamic> card(int u, String ch) {
      final d = jsonDecode(
        File('assets/tongbian/g3a/chinese-learn-unit$u.json')
            .readAsStringSync(),
      );
      Map<String, dynamic>? hit;
      void walk(Object? o) {
        if (o is Map<String, dynamic>) {
          final v = o[ch];
          if (v is Map<String, dynamic> && v.containsKey('pinyin')) hit = v;
          o.values.forEach(walk);
        } else if (o is List) {
          o.forEach(walk);
        }
      }

      walk(d);
      return hit!;
    }

    expect(card(6, '壳')['pinyin'], 'ké');
    expect(card(6, '角')['pinyin'], 'jué');
    expect(card(6, '角')['words'], ['角色']);
    expect(card(8, '大')['pinyin'], 'dài');
    expect(card(8, '大')['words'], ['大夫']);
    expect(card(5, '茸')['words'], ['毛茸茸']);
  });
}
