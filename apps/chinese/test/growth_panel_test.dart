import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/mastery.dart';
import 'package:lelexue_chinese/ui/growth_panel.dart';
import 'package:shared/widgets/widgets.dart';

/// CH-15-d：成长面板接入共通组件。
void main() {
  Map<String, dynamic> load(String n) =>
      jsonDecode(File('mastery-rules/$n').readAsStringSync())
          as Map<String, dynamic>;
  final m = ChineseMastery.fromJson(
    load('chinese.json'),
    load('chinese-xp.json'),
  );

  Future<void> pump(WidgetTester t, int xp, [Map<String, int> s = const {}]) =>
      t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: GrowthPanel(mastery: m, totalXp: xp, stars: s),
          ),
        ),
      );

  testWidgets('中间等级：Lv.2、经验条按本级区间', (t) async {
    await pump(t, 130, {'偏旁': 2});
    expect(t.widget<LevelBadge>(find.byType(LevelBadge)).level, 2);
    final bar = t.widget<XpBar>(find.byType(XpBar));
    expect(bar.current, 30);
    expect(bar.total, 150);
    expect(find.text('距下一级还差 120 经验'), findsOneWidget);
    expect(find.text('偏旁  ★★☆'), findsOneWidget);
  });

  testWidgets('零经验为 Lv.1，满级显示已满级', (t) async {
    await pump(t, 0);
    expect(t.widget<LevelBadge>(find.byType(LevelBadge)).level, 1);
    await pump(t, 5000);
    expect(find.text('已满级'), findsOneWidget);
    expect(t.widget<XpBar>(find.byType(XpBar)).current, 1);
  });
}
