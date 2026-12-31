import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/layout/math_layout.dart';
import 'package:lelexue_math/learn/learn_data.dart';
import 'package:lelexue_math/learn/learn_page.dart';
import 'package:material_ui/material_ui.dart';

// MA-139：hub 引用数学包时资源在 packages/lelexue_math/ 下，独立运行时在 assets/ 下；两种路径都要能读到。
const _svg =
    '<svg xmlns="http://www.w3.org/2000/svg" width="10" height="10"><rect width="10" height="10" fill="#f00"/></svg>';

class _FakeBundle extends CachingAssetBundle {
  _FakeBundle(this.files);
  final Map<String, String> files;
  final loaded = <String>[];

  @override
  Future<ByteData> load(String key) async {
    loaded.add(key);
    final v = files[key];
    if (v == null) throw FlutterError('Unable to load asset: $key');
    final b = Uint8List.fromList(utf8.encode(v));
    return ByteData.sublistView(b);
  }
}

void main() {
  // 40 课都有课图后，第一屏一律走「图下带看讲解入口」的同屏版，清单里没有可播片时不显示讲解；
  // 这里验的是清单经哪条资源路径读到，所以把首课的讲解挂到一个没有课图的课号（第 9 单元）上，仍走整页滚动版。
  const firstId = 'math.g3.v1.u09.l01';
  final manifestJson = jsonDecode(
    File('assets/pep/g3a/learn/explain_manifest.json').readAsStringSync(),
  );
  (manifestJson['lessons'] as List).first['lessonId'] = firstId;
  final manifestText = jsonEncode(manifestJson);
  const manifestPath = 'assets/pep/g3a/learn/explain_manifest.json';

  for (final prefix in ['packages/lelexue_math/', '']) {
    final label = prefix.isEmpty ? '独立运行路径' : 'hub 包路径';

    testWidgets('学页第一屏出现讲解文字（$label）', (t) async {
      final bundle = _FakeBundle({'$prefix$manifestPath': manifestText});
      await t.pumpWidget(
        MaterialApp(
          home: LearnPage(
            title: '学',
            lesson: LearnLesson(firstId, const [
              LearnScreen(type: 'scene', text: '情境'),
            ]),
            onLearned: () {},
            bundle: bundle,
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.byKey(const Key('learn-explain')), findsOneWidget);
      expect(bundle.loaded, contains('$prefix$manifestPath'));
    });

    testWidgets('单元卡缩略图可见（$label）', (t) async {
      final bundle = _FakeBundle({'${prefix}assets/t.svg': _svg});
      await t.pumpWidget(
        DefaultAssetBundle(
          bundle: bundle,
          child: const MaterialApp(
            home: Scaffold(
              body: MathEntryCard(
                title: '单元',
                thumb: 'assets/t.svg',
                thumbFallback: 'assets/none.svg',
                leading: Icons.menu_book,
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.byKey(const Key('entry-thumb')), findsOneWidget);
      expect(bundle.loaded, contains('${prefix}assets/t.svg'));
      expect(find.byIcon(Icons.menu_book), findsNothing);
    });
  }
}
