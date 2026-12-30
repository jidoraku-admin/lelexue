// 取回失败后网络恢复：下一次学习进度变化会先取回成功，再把本机（含失败期间学完的）一起传上去。
// 浏览器里驱动不了数学「学」的小检查屏，这里用入口集成测试覆盖。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lelexue_math/entry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';

const _learnJson = '''
{"source":"测试","authored_by":"ai","unit":1,"lessons":[
 {"lessonId":"math.g3.v1.u01.l01","screens":[
  {"type":"scene","text":"视视的问题"},
  {"type":"keypoints","text":"本课要点","keyPoints":["要点甲","要点乙","要点丙"]}
 ]}
]}''';

void main() {
  testWidgets('启动取回失败 → 网络恢复 → 学完一课：先取回成功再上传，包含这一课', (tester) async {
    var online = false;
    final gets = <http.Request>[];
    final posts = <Map<String, dynamic>>[];
    final client = MockClient((req) async {
      if (req.method == 'POST') {
        posts.add(jsonDecode(req.body) as Map<String, dynamic>);
        return http.Response('{}', 200);
      }
      gets.add(req);
      return online ? http.Response('[]', 200) : http.Response('boom', 500);
    });
    await tester.pumpWidget(
      MaterialApp(
        home: MathEntry(
          userId: UserId('recover-1'),
          onExit: () {},
          storage: InMemoryProgressStorage(),
          sessionToken: () => 'tok',
          dataPlatformBaseUrl: 'https://dp.example.com',
          httpClient: client,
          loadAsset: (f) async => f == 'assets/pep/g3a/learn/unit01.json'
              ? _learnJson
              : f.startsWith('assets/pep/g3a/learn/')
              ? '{"lessons":[]}'
              : File(f).readAsStringSync(),
          playIsland1Intro: false,
          playIsland2Unlock: false,
          unlockAllLessons: true,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(gets, isNotEmpty, reason: '启动时取回过一次（失败）');
    expect(posts, isEmpty, reason: '取回失败不能上传，免得盖掉服务端');

    online = true;
    Future<void> tap(String key) async {
      await tester.ensureVisible(find.byKey(Key(key)));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(Key(key)));
      await tester.pumpAndSettle();
    }

    await tap('math-unit01');
    await tap('math-lesson-1-1');
    await tap('lesson-step-learn');
    await tap('learn-next');
    await tap('learn-next');
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    expect(posts, isNotEmpty, reason: '恢复后学完一课，要把进度传上去');
    final learned = jsonEncode(posts.last);
    expect(learned, contains('math.g3.v1.u01.l01'));
  });
}
