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

/// 同一份目录，但去掉各单元的 storyFilm：只给与故事片无关、版面又会被单元页顶部
/// 「看故事」卡片挪动的 golden 用例用，免得以后每接一部故事片就要重拍 golden。
/// 测「看故事」卡片本身的用例请用 [testToc]（真实目录）或自带测试数据。
TextbookToc testTocWithoutStoryFilms() {
  final j =
      jsonDecode(File('$testVolumeDir/toc.json').readAsStringSync())
          as Map<String, dynamic>;
  for (final u in (j['units'] as List).cast<Map<String, dynamic>>()) {
    u.remove('storyFilm');
  }
  return TextbookToc.fromJson(j);
}

Future<TextbookToc> testTocLoaderWithoutStoryFilms() async =>
    testTocWithoutStoryFilms();
