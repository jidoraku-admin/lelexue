import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/progress_store.dart';
import 'package:lelexue_english/domain/progress.dart';
import 'package:lelexue_english/domain/unit.dart';
import 'package:lelexue_english/ui/acceptance_page.dart';
import 'package:lelexue_english/ui/dictation_page.dart';
import 'package:lelexue_english/ui/review_hub_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/unit_files.dart';

/// EN-T-498：验收答错 → 有补救清单 → 补救页进得去、不超宽；复习页听写按当前单元出词。
void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> failAcceptance(
    WidgetTester tester,
    Unit unit,
    Progress progress,
    String file,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: AcceptancePage(
          unit: unit,
          bank: loadAcceptanceBank(file),
          progress: progress,
          store: ProgressStore(unitCode: unit.code),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('acceptance-start')));
    await tester.pumpAndSettle();
    while (find
        .byKey(const ValueKey<String>('acceptance-next'))
        .evaluate()
        .isNotEmpty) {
      // 故意全选最后一个选项（与正确答案不同的概率高）；答对的题不影响本测试：
      // 只要总分 < 90% 即未通过。
      await tester.tap(
        find.byKey(const ValueKey<String>('acceptance-option-0')),
      );
      await tester.pump();
      final last = find.text('提交验收').evaluate().isNotEmpty;
      await tester.tap(find.byKey(const ValueKey<String>('acceptance-next')));
      await tester.pumpAndSettle();
      if (last) break;
    }
  }

  testWidgets('单元验收答错：显示「开始补一补」，补救页能进，补救后解除锁定', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    const file = 'pep/unit3.json';
    final unit = loadUnitFile(file);
    final progress = Progress();
    await failAcceptance(tester, unit, progress, file);

    expect(find.text('未通过，需要补一补'), findsOneWidget);
    // 交卷后逐题显示对错（做题时不提示）：每题一张，答错的有正确答案。
    expect(find.text('逐题对错'), findsOneWidget);
    expect(
      find.byKey(
        const ValueKey<String>('acceptance-review-0'),
        skipOffstage: false,
      ),
      findsOneWidget,
    );
    expect(find.textContaining('正确答案：', skipOffstage: false), findsWidgets);
    // 未通过不给星，只写还差几题就通过。
    expect(
      find.byKey(const ValueKey<String>('acceptance-stars')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey<String>('acceptance-need-more')),
      findsOneWidget,
    );
    expect(find.textContaining('题就通过'), findsOneWidget);
    expect(progress.remediationPending, isTrue);
    expect(find.text('补救已完成。两次验收之间需要间隔 2 小时，稍后再来挑战。'), findsNothing);
    final remedy = find.byKey(const ValueKey<String>('acceptance-remediation'));
    expect(remedy, findsOneWidget);

    await tester.ensureVisible(remedy);
    await tester.pumpAndSettle();
    await tester.tap(remedy);
    await tester.pumpAndSettle();
    final next = find.byKey(const ValueKey<String>('remediation-next'));
    expect(next, findsOneWidget);
    // 桌面宽度下内容列不超过 900。
    expect(tester.getSize(next).width, lessThanOrEqualTo(900));

    while (find
        .byKey(const ValueKey<String>('remediation-next'))
        .evaluate()
        .isNotEmpty) {
      await tester.tap(
        find.byKey(const ValueKey<String>('remediation-option-0')),
      );
      await tester.pump();
      final last = find.text('完成补一补').evaluate().isNotEmpty;
      await tester.tap(find.byKey(const ValueKey<String>('remediation-next')));
      await tester.pumpAndSettle();
      if (last) break;
    }
    expect(progress.remediationPending, isFalse);
    // 补救完成后回到验收页：显示「补救已完成」和「再考一次」，不再说没有补救题。
    await tester.pumpAndSettle();
    final back = find.text('返回验收');
    await tester.ensureVisible(back);
    await tester.tap(back);
    await tester.pumpAndSettle();
    // 回到验收页：先说「补救已完成」，再说还要等多久，不再说没有补救题。
    expect(find.text('补一补已完成！'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('acceptance-no-remediation')),
      findsNothing,
    );
    expect(find.textContaining('后可以再考'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('acceptance-blocked-back')),
      findsOneWidget,
    );
  });

  testWidgets('验收页桌面宽度下「下一题」不超过 900', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    const file = 'pep/unit1.json';
    await tester.pumpWidget(
      MaterialApp(
        home: AcceptancePage(
          unit: loadUnitFile(file),
          bank: loadAcceptanceBank(file),
          progress: Progress(),
          store: const ProgressStore(unitCode: 'Unit 1'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('acceptance-start')));
    await tester.pumpAndSettle();
    expect(
      tester
          .getSize(find.byKey(const ValueKey<String>('acceptance-next')))
          .width,
      lessThanOrEqualTo(900),
    );
  });

  testWidgets('复习页听写用当前单元的数据文件', (tester) async {
    const file = 'pep/unit3.json';
    await tester.pumpWidget(
      MaterialApp(
        home: ReviewHubPage(
          unit: loadUnitFile(file),
          progress: Progress(),
          store: const ProgressStore(unitCode: 'Unit 3'),
          bank: loadAcceptanceBank(file),
          unitAsset: 'assets/data/$file',
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('open-dictation')));
    await tester.pumpAndSettle();
    final page = tester.widget<DictationPage>(find.byType(DictationPage));
    expect(page.unitAsset, 'assets/data/$file');
  });
}
