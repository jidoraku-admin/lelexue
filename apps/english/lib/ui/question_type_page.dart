import 'package:material_ui/material_ui.dart';

import '../data/question_type_bank.dart';
import '../data/speech_player.dart';
import 'question_router.dart';

/// 题型挑战（WBS 25.3，英语-303）：把听选（含播放器）、句型转换、补全对话、
/// 阅读判断四类题接入单元地图。列出本单元已有题库的题型，点开即用 [buildQuestionPage] 路由。
class QuestionTypePage extends StatefulWidget {
  const QuestionTypePage({
    super.key,
    required this.assetPath,
    this.repository = const QuestionTypeBankRepository(),
  });

  final String assetPath;
  final QuestionTypeBankRepository repository;

  @override
  State<QuestionTypePage> createState() => _QuestionTypePageState();
}

class _QuestionTypePageState extends State<QuestionTypePage> {
  late final Future<Map<String, String>> _future = widget.repository.load(
    widget.assetPath,
  );

  void _open(String itemType, String title, String bank) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => QuestionTypeRunPage(
          itemType: itemType,
          title: title,
          bankSource: bank,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('题型挑战')),
      body: FutureBuilder<Map<String, String>>(
        future: _future,
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final banks = snap.data!;
          final entries = [
            for (final e in questionTypeEntries)
              if (banks.containsKey(e.itemType)) e,
          ];
          if (entries.isEmpty) {
            return const Center(
              key: Key('qtype-empty'),
              child: Text('这个单元的题型挑战还在准备中'),
            );
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              for (final e in entries)
                Card(
                  child: ListTile(
                    key: Key('qtype-${e.itemType}'),
                    title: Text(e.title),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _open(e.itemType, e.title, banks[e.itemType]!),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// 一个题型的作答页：外壳负责标题与发音，题目交给路由出来的页面。
class QuestionTypeRunPage extends StatefulWidget {
  const QuestionTypeRunPage({
    super.key,
    required this.itemType,
    required this.title,
    required this.bankSource,
    this.onFinished,
  });

  final String itemType;
  final String title;
  final String bankSource;

  /// 答完全部题目后回调（得分、题数）；按课入口用它记星级。
  final void Function(int score, int total)? onFinished;

  @override
  State<QuestionTypeRunPage> createState() => _QuestionTypeRunPageState();
}

class _QuestionTypeRunPageState extends State<QuestionTypeRunPage> {
  final SpeechPlayer _speech = SpeechPlayer();

  @override
  void dispose() {
    _speech.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Widget? page;
    try {
      page = buildQuestionPage(
        widget.itemType,
        widget.bankSource,
        onFinished: widget.onFinished,
        // audioKey 即语音索引的键（英文原文）。
        onSpeak: (audioKey, rate) => _speech.speak(audioKey),
      );
    } catch (_) {
      page = null;
    }
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: SafeArea(child: page ?? const Center(child: Text('这类题暂时打不开'))),
    );
  }
}
