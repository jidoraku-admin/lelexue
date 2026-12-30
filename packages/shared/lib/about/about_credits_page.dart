import 'package:material_ui/material_ui.dart';

import '../widgets/lx_frame.dart';
import '../widgets/lx_ui.dart';
import 'attribution.dart';

/// 「关于 · 版权与致谢」：按科目分组列出素材的来源、许可与署名，条目可展开。
/// 数据见 assets/about/attributions.json；[loader] 供测试注入。
class AboutCreditsPage extends StatelessWidget {
  const AboutCreditsPage({
    super.key,
    this.appVersion,
    this.loader = loadAttributions,
  });

  static const String routeName = '/about';

  final String? appVersion;
  final Future<Map<String, List<AttributionEntry>>> Function() loader;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: LxColors.background,
      appBar: AppBar(title: const Text('关于 · 版权与致谢')),
      body: SafeArea(
        child: FutureBuilder<Map<String, List<AttributionEntry>>>(
          future: loader(),
          builder: (context, snap) {
            if (snap.hasError) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('署名数据读取失败', style: TextStyle(fontSize: 16)),
                ),
              );
            }
            if (!snap.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final data = snap.data!;
            return LxContentFrame(
              child: ListView(
                key: const Key('about-list'),
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                children: [
                  const Text(
                    '乐乐学',
                    key: Key('about-app-name'),
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
                  ),
                  if (appVersion != null && appVersion!.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        '版本 $appVersion',
                        key: const Key('about-version'),
                        style: const TextStyle(fontSize: 14),
                      ),
                    ),
                  const SizedBox(height: 8),
                  const Text(
                    '感谢下列素材的作者与开源项目。点开条目可看来源、许可与署名。',
                    style: TextStyle(fontSize: 14),
                  ),
                  for (final subject in kAttributionSubjects)
                    ..._section(subject, data[subject] ?? const []),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  List<Widget> _section(String subject, List<AttributionEntry> entries) => [
        Padding(
          padding: const EdgeInsets.only(top: 20, bottom: 8),
          child: Text(
            subject,
            key: Key('about-subject-$subject'),
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
        ),
        if (entries.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text('暂无需署名的第三方素材', style: TextStyle(fontSize: 14)),
          ),
        for (final e in entries) _EntryTile(entry: e),
      ];
}

class _EntryTile extends StatelessWidget {
  const _EntryTile({required this.entry});
  final AttributionEntry entry;

  Widget _row(String label, String value, {Key? key}) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: SelectableText.rich(
          key: key,
          TextSpan(
            style: const TextStyle(fontSize: 14, height: 1.5),
            children: [
              TextSpan(
                text: '$label：',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              TextSpan(text: value),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ExpansionTile(
        key: Key('about-entry-${entry.subject}-${entry.title}'),
        tilePadding: const EdgeInsets.symmetric(horizontal: 16),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        title: Text(
          entry.title,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        subtitle: Text(entry.license, style: const TextStyle(fontSize: 14)),
        children: [
          _row('科目', entry.subject),
          _row('来源', entry.source),
          _row('许可', entry.license),
          _row('署名', entry.credit, key: const Key('about-credit')),
          if (entry.url != null) _row('链接', entry.url!),
        ],
      ),
    );
  }
}
