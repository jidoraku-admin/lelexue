import 'volume_paths.dart';

import 'dart:convert';
import 'dart:io';

import 'package:lelexue_chinese/domain/textbook_toc.dart';

/// 测试用课本目录：直接读 assets/tongbian/g3a/toc.json（避免在 fake async 里走真实资源 IO）。
TextbookToc testToc() => TextbookToc.fromJson(
  jsonDecode(File('$testVolumeDir/toc.json').readAsStringSync())
      as Map<String, dynamic>,
);

Future<TextbookToc> testTocLoader() async => testToc();
