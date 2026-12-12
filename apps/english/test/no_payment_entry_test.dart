import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// WBS 17.4（EN-T-089）：学生端无付费入口。
// 检查界面层源码、入口与依赖中不出现付费相关词与插件。
const _banned = [
  '购买',
  '付费',
  '支付',
  '充值',
  '会员',
  '订阅',
  '价格',
  '优惠',
  '¥',
  '￥',
  '钻石',
  'purchase',
  'payment',
  'subscri',
  'premium',
  'checkout',
  'paywall',
];
const _bannedDeps = [
  'in_app_purchase',
  'purchases_flutter',
  'flutter_stripe',
  'pay',
  'fluwx',
  'tobias',
  'razorpay_flutter',
];

void main() {
  test('界面层与入口源码无付费入口', () {
    final files = <File>[
      ...Directory('lib/ui')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart')),
      File('lib/entry.dart'),
      File('lib/main.dart'),
    ];
    expect(files, isNotEmpty);
    final hits = <String>[];
    for (final f in files) {
      final text = f.readAsStringSync().toLowerCase();
      for (final w in _banned) {
        if (text.contains(w)) hits.add('${f.path}: $w');
      }
    }
    expect(hits, isEmpty);
  });

  test('依赖中无支付插件', () {
    final deps = File('pubspec.yaml').readAsLinesSync().map((l) => l.trim());
    final hits = <String>[];
    for (final d in _bannedDeps) {
      if (deps.any((l) => l.startsWith('$d:'))) hits.add(d);
    }
    expect(hits, isEmpty);
  });
}
