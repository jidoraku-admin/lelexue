/// 版本、年级、册的选择页与页头（S-52-c，textbook-edition-contract 第 2 节）。
library;

import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/ui_kit.dart';

import 'edition_nav.dart';
import 'registry.dart';

/// 读学科 editions.json 并解析；没有资源路径、读不到或没有已发布册时返回 null
/// （学科未迁移，hub 沿用旧入口，不显示导航）。
typedef EditionCatalogLoader = Future<EditionCatalog?> Function(
    SubjectModule module);

Future<EditionCatalog?> loadEditionCatalogFromAssets(
    SubjectModule module) async {
  final asset = module.editionsAsset;
  if (asset == null) return null;
  try {
    final text = await rootBundle.loadString(asset);
    final catalog = EditionCatalog.parse(jsonDecode(text));
    return catalog.defaultChoice == null ? null : catalog;
  } catch (_) {
    return null;
  }
}

/// 首页学科卡用的版本册次，如「人教版 三年级 上册」：读各科 editions.json 的默认册。
/// 路径取注册表登记的，没登记按 `packages/lelexue_<学科>/assets/editions.json` 约定；读不到返回 null。
Future<String?> loadVolumeLabelFromAssets(SubjectModule module) async {
  final asset = module.editionsAsset ??
      'packages/lelexue_${module.code.wireName}/assets/editions.json';
  try {
    final json = jsonDecode(await rootBundle.loadString(asset, cache: false));
    final c = EditionCatalog.parse(json);
    final d = c.defaultChoice;
    if (d != null) {
      final label = choiceLabel(c, d);
      if (label.isNotEmpty) return label;
    }
    // 物理的 editions.json 没有年级层（版本 → 册，册名已含年级）：按默认版本册取「版本名 册名」。
    if (json is Map && json['editions'] is List) {
      for (final e in json['editions'] as List) {
        if (e is! Map || e['code'] != json['defaultEdition']) continue;
        for (final v in (e['volumes'] as List? ?? const [])) {
          if (v is Map &&
              v['code'] == json['defaultVolume'] &&
              v['status'] == 'published') {
            return '${e['name']} ${v['name']}';
          }
        }
      }
    }
    return null;
  } catch (_) {
    return null;
  }
}

/// 册次统一写成「人教版 三年级 上册」（版本 年级 册，空格分隔，册带「册」字）。
/// 各科数据里写法不一（「人教版三年级上」「人教版 八年级上册」…）：能拆出版本、年级、上/下册就重排，
/// 拆不出来原样返回，不丢字。
String normalizeVolumeLabel(String raw) {
  final m = RegExp(
    r'^\s*(\S*?版)\s*([一二三四五六七八九十]+年级|[七八九]年级)\s*([上下全])\s*册?\s*$',
  ).firstMatch(raw);
  if (m == null) return raw.trim();
  return '${m.group(1)} ${m.group(2)} ${m.group(3)}册';
}

/// 目录里一共有几个已发布的册；只有一个时没有可改选的内容，页头不显示。
int volumeCount(EditionCatalog catalog) => [
      for (final e in catalog.editions)
        for (final g in e.grades) ...g.volumes,
    ].length;

/// 当前册的显示名（版本 年级 册），全部来自数据。
String choiceLabel(EditionCatalog catalog, VolumeChoice c) {
  for (final e in catalog.editions) {
    if (e.code != c.edition) continue;
    for (final g in e.grades) {
      if (g.grade != c.grade) continue;
      for (final v in g.volumes) {
        if (v.volume == c.volume) return '${e.name} ${g.name} ${v.name}';
      }
    }
  }
  return '';
}

/// 页头：当前册 + 「改选」。任何时候可改选（契约 2.3 第 4 条）。
class EditionHeader extends StatelessWidget {
  const EditionHeader({
    super.key,
    required this.label,
    required this.onChange,
  });

  final String label;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(
              horizontal: UiTokens.pagePadding, vertical: 4),
          child: Row(
            children: [
              Expanded(child: Text(label, key: const Key('edition-label'))),
              TextButton(
                key: const Key('edition-change'),
                onPressed: onChange,
                child: const Text('改选'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 逐层选择页：版本 → 年级 → 册，单选项层级自动跳过；选定后回调 [onChosen]。
class EditionChoosePage extends StatefulWidget {
  const EditionChoosePage({
    super.key,
    required this.subjectName,
    required this.catalog,
    required this.onChosen,
    this.onCancel,
  });

  final String subjectName;
  final EditionCatalog catalog;
  final ValueChanged<VolumeChoice> onChosen;

  /// 非 null 时（改选）显示返回，回到原来的册。
  final VoidCallback? onCancel;

  @override
  State<EditionChoosePage> createState() => _EditionChoosePageState();
}

class _EditionChoosePageState extends State<EditionChoosePage> {
  late final EditionNavigator _nav = EditionNavigator(widget.catalog);
  bool _notified = false;

  @override
  Widget build(BuildContext context) {
    final step = _nav.next();
    final done = step.choice;
    if (done != null) {
      // 剩下的层级都只有一个选项时直接选定，不再显示选择页。
      if (!_notified) {
        _notified = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) widget.onChosen(done);
        });
      }
      return const Scaffold(body: SizedBox.shrink());
    }
    final level = step.level!;
    final title = switch (level) {
      NavLevel.edition => '选版本',
      NavLevel.grade => '选年级',
      NavLevel.volume => '选册',
    };
    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.subjectName}：$title'),
        leading: widget.onCancel == null
            ? null
            : BackButton(onPressed: widget.onCancel),
      ),
      body: UiContentFrame(
        child: ListView(
          padding: const EdgeInsets.all(UiTokens.pagePadding),
          children: [
            for (final o in step.options)
              Card(
                child: ListTile(
                  key: Key('nav-${level.name}-${o.key}'),
                  title: Text(o.name),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => setState(() {
                    switch (level) {
                      case NavLevel.edition:
                        _nav.selectEdition(o.key);
                      case NavLevel.grade:
                        _nav.selectGrade(int.parse(o.key));
                      case NavLevel.volume:
                        _nav.selectVolume(o.key);
                    }
                  }),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
