import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  const dir = 'assets/tongbian/g3a/';
  test('CH-165 spot-u5-2/4/5 按第二轮结论换题，错字位置与选项唯一', () {
    final d = jsonDecode(
        File('${dir}chinese-g3a-spot-items.json').readAsStringSync());
    final found = <String, Map<String, dynamic>>{};
    void walk(dynamic o) {
      if (o is Map<String, dynamic>) {
        final id = o['id'];
        if (id is String && id.startsWith('spot-u5-')) found[id] = o;
        o.values.forEach(walk);
      } else if (o is List) {
        o.forEach(walk);
      }
    }

    walk(d);
    const want = {'spot-u5-2': '盛', 'spot-u5-4': '拢', 'spot-u5-5': '搭'};
    want.forEach((id, right) {
      final it = found[id]!;
      final e = (it['errors'] as List).first as Map<String, dynamic>;
      final text = it['text'] as String;
      expect(e['right'], right);
      expect(text[e['at'] as int], e['wrong']);
      expect((e['options'] as List).first, right);
      expect((e['options'] as List).toSet().length, 3);
    });
    final raw = jsonEncode(d);
    for (final bad in ['建康', '丞认', '站胜']) {
      expect(raw.contains(bad), isFalse);
    }
  });

  test('CH-165 unit6 sfw188/189、unit7 sfw22_41 干扰项换成教材词', () {
    String raw(String f) => File('$dir$f').readAsStringSync();
    final u6 = raw('chinese-unit6.json');
    final u7 = raw('chinese-unit7.json');
    for (final bad in ['光秃秃', '稀稀落落', '东倒西歪']) {
      expect(u6.contains('"$bad"'), isFalse);
    }
    for (final bad in ['大雨滂沱', '寒风刺骨']) {
      expect(u7.contains('"$bad"'), isFalse);
    }
  });
}
