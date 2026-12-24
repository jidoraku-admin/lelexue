import '../feedback_entry.dart';

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import 'lx_loading_view.dart';
import '../data/unit_repository.dart';
import '../domain/unit.dart';

/// 遮词自测：单元词表可选遮住中文或英文，点词翻开对照，对错自己心里记。
/// 不计时、不打分、不记录（EN-T-307）。
class CoverWordPage extends StatefulWidget {
  const CoverWordPage({super.key, required this.assetPath});

  final String assetPath;

  @override
  State<CoverWordPage> createState() => _CoverWordPageState();
}

class _CoverWordPageState extends State<CoverWordPage> {
  late final Future<Unit> _future = const UnitRepository().load(
    widget.assetPath,
  );

  /// true：遮住中文（看英文想意思）；false：遮住英文（看中文想单词）。
  bool _coverZh = true;
  final Set<String> _opened = {};

  void _switchSide(bool coverZh) {
    setState(() {
      _coverZh = coverZh;
      _opened.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('遮词自测'),
        actions: [englishReportButton(gameId: 'cover_word')],
      ),
      body: FutureBuilder<Unit>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('加载失败：${snapshot.error}'));
          }
          if (!snapshot.hasData) {
            return const LxLoadingView();
          }
          final words = snapshot.data!.words;
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    (_coverZh ? LxButton.primary : LxButton.secondary)(
                      key: const Key('cover-zh'),
                      label: '遮中文',
                      expand: false,
                      onPressed: () => _switchSide(true),
                    ),
                    const SizedBox(width: 12),
                    (!_coverZh ? LxButton.primary : LxButton.secondary)(
                      key: const Key('cover-en'),
                      label: '遮英文',
                      expand: false,
                      onPressed: () => _switchSide(false),
                    ),
                  ],
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(bottom: 8),
                child: Text('点一下词条翻开对照，对不对自己心里记就好。'),
              ),
              Expanded(
                child: ListView.builder(
                  itemCount: words.length,
                  itemBuilder: (context, i) {
                    final w = words[i];
                    final open = _opened.contains(w.en);
                    final shown = _coverZh ? w.en : w.zh;
                    final hidden = _coverZh ? w.zh : w.en;
                    return LxCard(
                      padding: EdgeInsets.zero,
                      onTap: () => setState(() {
                        if (!_opened.add(w.en)) _opened.remove(w.en);
                      }),
                      child: ListTile(
                        key: Key('cover-item-$i'),
                        title: Text(shown),
                        trailing: Text(open ? hidden : '？？？'),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
