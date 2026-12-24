import '../feedback_entry.dart';

import 'package:material_ui/material_ui.dart';

import 'lx_loading_view.dart';
import '../data/unit_repository.dart';
import '../domain/recognize_from_unit.dart';
import '../domain/unit.dart';
import 'recognize_page.dart';

/// 看图选词：游戏大厅入口，加载单元词表后交给 [RecognizePage]。
class RecognizeGamePage extends StatefulWidget {
  const RecognizeGamePage({super.key, required this.assetPath});

  final String assetPath;

  @override
  State<RecognizeGamePage> createState() => _RecognizeGamePageState();
}

class _RecognizeGamePageState extends State<RecognizeGamePage> {
  late final Future<Unit> _future = const UnitRepository().load(
    widget.assetPath,
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('看图选词'),
        actions: [englishReportButton(gameId: 'recognize_game')],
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
          return RecognizePage(
            questions: recognizeQuestionsFromWords(snapshot.data!.words),
          );
        },
      ),
    );
  }
}
