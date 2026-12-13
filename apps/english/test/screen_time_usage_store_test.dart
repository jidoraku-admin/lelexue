import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/screen_time_limit.dart';
import 'package:lelexue_english/domain/screen_time_usage_store.dart';
import 'package:lelexue_english/ui/screen_time_scope.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MemStore implements ScreenTimeUsageStore {
  _MemStore(this.total);
  Duration total;

  @override
  Future<Duration> load(DateTime day) async => total;

  @override
  Future<void> save(DateTime day, Duration t) async {
    total = t;
  }
}

void main() {
  const cfg = ScreenTimeConfig(
    dailyLimit: Duration(minutes: 3),
    warnBefore: Duration(minutes: 1),
  );

  test('Prefs 存储：同日读回，跨日清零', () async {
    SharedPreferences.setMockInitialValues({});
    final s = PrefsScreenTimeUsageStore();
    final d = DateTime(2026, 12, 13);
    expect(await s.load(d), Duration.zero);
    await s.save(d, const Duration(seconds: 95));
    expect(await s.load(d), const Duration(seconds: 95));
    expect(await s.load(DateTime(2026, 12, 14)), Duration.zero);
  });

  testWidgets('重启后接着累计：已存 2 分钟再过 1 分钟即超限', (t) async {
    final store = _MemStore(const Duration(minutes: 2));
    await t.pumpWidget(
      MaterialApp(
        home: ScreenTimeScope(
          enabled: true,
          tick: const Duration(minutes: 1),
          configProvider: () => cfg,
          usageStore: store,
          child: const Scaffold(body: Text('content')),
        ),
      ),
    );
    await t.pump();
    expect(find.textContaining('快到'), findsOneWidget);
    await t.pump(const Duration(minutes: 1));
    expect(find.textContaining('已经到'), findsOneWidget);
    expect(store.total, const Duration(minutes: 3));
    await t.pumpWidget(const SizedBox());
  });
}
