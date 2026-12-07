import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

// MA-05-b：视视占位形象（0050 第一条）：透明底 PNG，1x/2x/3x。
const _root = 'assets/images/shishi';
const _cases = <String, int>{
  'shishi.png': 128,
  '2.0x/shishi.png': 256,
  '3.0x/shishi.png': 384,
};

void main() {
  for (final e in _cases.entries) {
    test('视视占位图 ${e.key} 尺寸与透明通道', () {
      final b = File('$_root/${e.key}').readAsBytesSync();
      expect(b.sublist(1, 4), [0x50, 0x4e, 0x47]);
      final bd = ByteData.sublistView(b);
      expect(bd.getUint32(16), e.value);
      expect(bd.getUint32(20), e.value);
      expect(b[25], 6, reason: '颜色类型须为 RGBA（透明底）');
    });
  }
}
