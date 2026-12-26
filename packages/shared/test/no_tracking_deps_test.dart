import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// S-74-f：apps/* 与 packages/shared 的依赖（含传递依赖）里没有统计、广告、崩溃上报、
/// 归因类第三方包（legal-review-checklist.md 第 1 节「明确没有的」，儿童规定第 13 条）。
/// 新增此类依赖须先过法务复核，再改本名单。
void main() {
  const forbidden = <String>{
    'firebase_core', 'firebase_analytics', 'firebase_crashlytics',
    'firebase_messaging', 'firebase_performance', 'firebase_remote_config',
    'sentry', 'sentry_flutter', 'bugsnag_flutter', 'datadog_flutter_plugin',
    'amplitude_flutter', 'mixpanel_flutter', 'segment_analytics', 'posthog_flutter',
    'appsflyer_sdk', 'adjust_sdk', 'branch_sdk', 'facebook_app_events',
    'google_mobile_ads', 'unity_ads_plugin', 'applovin_max', 'admob_flutter',
    'umeng_common_sdk', 'umeng_analytics_plugin', 'flutter_bugly', 'talkingdata_flutter',
    'google_analytics', 'matomo_tracker', 'clarity_flutter', 'uxcam',
    'geolocator', 'location', 'in_app_purchase', 'fluwx', 'tobias',
  };

  List<File> locks() {
    final out = <File>[];
    for (final root in [Directory('../../apps'), Directory('..')]) {
      if (!root.existsSync()) continue;
      for (final d in root.listSync().whereType<Directory>()) {
        final f = File(d.path + '/pubspec.lock');
        if (f.existsSync()) out.add(f);
      }
    }
    return out;
  }

  test('至少读到 6 个应用与共享包的 pubspec.lock', () {
    expect(locks().length, greaterThanOrEqualTo(7));
  });

  test('依赖树里没有统计、广告、崩溃上报、定位或支付类包', () {
    final hits = <String>[];
    final name = RegExp(r'^  ([a-z0-9_]+):\s*$');
    for (final f in locks()) {
      for (final line in f.readAsLinesSync()) {
        final m = name.firstMatch(line);
        if (m != null && forbidden.contains(m.group(1))) {
          hits.add(f.path + ': ' + m.group(1)!);
        }
      }
    }
    expect(hits, isEmpty, reason: '出现须法务复核的第三方包：$hits');
  });
}
