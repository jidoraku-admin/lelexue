// 课本目录：界面上的单元与课的叫法与课本一致（S-45-z 真人反馈，2026-12-14）。
// 目录来自 assets/<版本>/<册>/toc.json（CH-69-b，决定 0082：只换数据就能换版本、换册），代码不写死课本内容。
// 只用课次与课题名称，不含课文原文（0003、0012）。

import 'dart:convert';

import 'package:flutter/foundation.dart' show FlutterError;
import 'package:flutter/services.dart';
import 'package:shared/story_film/story_film.dart' show StoryFilm;

import '../data/asset_paths.dart';

/// 缺省版本、册（统编版当前册）；hub 不传版本、册时使用（S-54-a 第 2 节）。
/// 与 [defaultChineseEdition]、[defaultChineseVolume] 同一份（只在 asset_paths.dart 定义，editions.json 为准）。
const defaultTextbookEdition = defaultChineseEdition;
const defaultTextbookVolume = defaultChineseVolume;

/// 一课：课次、课题与该课对应的剧情章。
class TextbookLesson {
  const TextbookLesson(
    this.no,
    this.title, [
    this.stories = const [],
    this.skim = false,
  ]);

  factory TextbookLesson.fromJson(Map<String, dynamic> json) => TextbookLesson(
    json['no'] as int,
    json['title'] as String,
    ((json['stories'] as List?) ?? const []).cast<int>(),
    json['skim'] == true,
  );

  /// 课次（全册连续编号）。
  final int no;

  /// 课题。
  final String title;

  /// 放在本课下的剧情章号。
  final List<int> stories;

  /// 略读课文（教材目录带 * 的课，CH-97）。
  final bool skim;

  /// 界面叫法，如「第 1 课 大青树下的小学」；略读课文加 *。
  String get label => skim ? '第 $no 课 $title*' : '第 $no 课 $title';
}

/// 一个单元：序号与课。
class TextbookUnit {
  const TextbookUnit(
    this.no,
    this.lessons, [
    this.thumb,
    this.storyFilm,
    this.kind,
    this.name,
  ]);

  factory TextbookUnit.fromJson(Map<String, dynamic> json) => TextbookUnit(
    json['unit'] as int,
    [
      for (final l in (json['lessons'] as List).cast<Map<String, dynamic>>())
        TextbookLesson.fromJson(l),
    ],
    json['thumb'] as String?,
    // 没有 storyFilm 或格式不对时为 null，单元页不显示「看故事」（CH-78）。
    StoryFilm.tryFromJson(json['storyFilm']),
    json['kind'] as String?,
    json['name'] as String?,
  );

  /// 单元主题名（目录数据可选字段 `name`，如「学校生活」）；没有为 null，只显示「第N单元」。
  final String? name;

  /// 单元性质，如「阅读策略单元」「习作单元」；普通单元为 null（CH-97）。
  final String? kind;

  /// 单元故事片（S-59-f 数据项）；没有片子为 null。
  final StoryFilm? storyFilm;

  final int no;

  /// 单元缩略图，相对册目录（如 thumb/unit1.svg，CH-71）；没有时回退学科主插画。
  final String? thumb;
  final List<TextbookLesson> lessons;

  /// 本单元全部剧情章号。
  List<int> get stories => [for (final l in lessons) ...l.stories];
}

/// 一册课本目录（来自 toc.json）。
class TextbookToc {
  const TextbookToc({
    required this.edition,
    required this.volume,
    required this.editionName,
    required this.volumeName,
    required this.units,
  });

  factory TextbookToc.fromJson(Map<String, dynamic> json) {
    final units = [
      for (final u in (json['units'] as List).cast<Map<String, dynamic>>())
        TextbookUnit.fromJson(u),
    ];
    if (units.isEmpty) throw const FormatException('toc.json 没有单元');
    return TextbookToc(
      edition: json['edition'] as String,
      volume: json['volume'] as String,
      editionName: json['editionName'] as String,
      volumeName: json['volumeName'] as String,
      units: units,
    );
  }

  final String edition;
  final String volume;

  /// 版本显示名，如「统编版」。
  final String editionName;

  /// 册显示名，如「三年级上册」。
  final String volumeName;
  final List<TextbookUnit> units;

  /// 单元数（取自目录长度）。
  int get unitCount => units.length;

  /// 起始单元序号（目录第一个单元）。
  int get firstUnit => units.first.no;

  /// 单元序号列表，按目录顺序。
  List<int> get unitNumbers => [for (final u in units) u.no];

  TextbookUnit? unit(int no) {
    for (final u in units) {
      if (u.no == no) return u;
    }
    return null;
  }

  /// 单元的课；未知单元返回空列表。
  List<TextbookLesson> lessonsOf(int unit) =>
      this.unit(unit)?.lessons ?? const [];

  /// 某课的界面叫法；目录里没有时回退到「第 N 课」。
  String lessonLabel(int unit, int lesson) {
    for (final l in lessonsOf(unit)) {
      if (l.no == lesson) return l.label;
    }
    return '第 $lesson 课';
  }

  /// 该单元第一课（没有课时为 null）。
  TextbookLesson? firstLessonOf(int unit) {
    final ls = lessonsOf(unit);
    return ls.isEmpty ? null : ls.first;
  }

  /// 剧情章的界面标题：章挂在哪一课就写哪一课的课名（单元只有一章时也是，不再只写单元）。
  String storyLabel(int chapter) {
    for (final u in units) {
      for (final l in u.lessons) {
        if (l.stories.contains(chapter)) {
          return '${l.label} · 剧情';
        }
      }
    }
    return '第 $chapter 章 · 剧情';
  }

  /// 资源键：先带包前缀（hub 依赖引用），再不带。
  static List<String> assetKeys(String edition, String volume) => [
    'packages/lelexue_chinese/assets/$edition/$volume/toc.json',
    'assets/$edition/$volume/toc.json',
  ];
}

const _cnDigits = ['', '一', '二', '三', '四', '五', '六', '七', '八', '九'];

/// 1～99 的中文数字（十、十一、二十、二十五）；超出范围返回阿拉伯数字。
String chineseNumber(int n) {
  if (n < 1 || n > 99) return '$n';
  if (n < 10) return _cnDigits[n];
  final tens = n ~/ 10, ones = n % 10;
  return '${tens == 1 ? '' : _cnDigits[tens]}十${_cnDigits[ones]}';
}

/// 单元叫法，如「第一单元」「第十二单元」。
String chineseUnitLabel(int unit) =>
    unit >= 1 && unit <= 99 ? '第${chineseNumber(unit)}单元' : '第 $unit 单元';

/// 读取一册目录；缺省为 [defaultTextbookEdition]/[defaultTextbookVolume]。
/// 指定的版本、册读不到时回落到缺省册（S-54-a 第 2.2 节），缺省册也读不到才抛错。
Future<TextbookToc> loadTextbookToc({
  String? edition,
  String? volume,
  AssetBundle? bundle,
}) async {
  final b = bundle ?? rootBundle;
  final wanted = [
    if (edition != null && volume != null) (edition, volume),
    (defaultTextbookEdition, defaultTextbookVolume),
  ];
  Object? lastError;
  for (final (e, v) in wanted) {
    for (final key in TextbookToc.assetKeys(e, v)) {
      try {
        final raw = await b.loadString(key);
        return TextbookToc.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      } on FlutterError catch (err) {
        lastError = err;
      }
    }
  }
  throw lastError!;
}
