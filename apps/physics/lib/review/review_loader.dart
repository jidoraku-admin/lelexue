// 复习入口加载器（PH-IN-3）：读取某一章复习题库，生成复习卡后进入 [ReviewPage]。
// 复习调度簿尚无持久化，入口先按本章全部知识点出题（每次 3 点 × 每点 2 题）。
import 'package:material_ui/material_ui.dart';
import 'package:shared/spaced_review/spaced_review.dart';

import '../data/question_bank.dart';
import 'review_page.dart';
import 'review_session.dart';

/// 各章复习入口：标题、题库文件、知识点名称。
class ReviewChapter {
  const ReviewChapter(this.title, this.asset, this.names);

  final String title;
  final String asset;
  final Map<String, String> names;
}

const reviewChapters = <ReviewChapter>[
  ReviewChapter('第一章 复习', ch01ReviewAsset, ch01KnowledgePointNames),
  ReviewChapter('第二章 复习', ch02ReviewAsset, ch02KnowledgePointNames),
  ReviewChapter('第三章 复习', ch03ReviewAsset, ch03KnowledgePointNames),
  ReviewChapter('第四章 复习', ch04ReviewAsset, ch04KnowledgePointNames),
  ReviewChapter('第五章 复习', ch05ReviewAsset, ch05KnowledgePointNames),
  ReviewChapter('第六章 复习', ch06ReviewAsset, ch06KnowledgePointNames),
];

class ReviewLoader extends StatelessWidget {
  const ReviewLoader({super.key, required this.chapter});

  final ReviewChapter chapter;

  Future<ReviewSession> _load(BuildContext context) async {
    final text = await DefaultAssetBundle.of(context).loadString(chapter.asset);
    final bank = const QuestionBankLoader().parse(text);
    return ReviewSelector(bank, names: chapter.names).build(
      DailyReviewPlan(
        knowledgePointIds: chapter.names.keys.toList(),
        overflow: 0,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<ReviewSession>(
      future: _load(context),
      builder: (context, snapshot) {
        if (snapshot.hasData) {
          return ReviewPage(
            title: chapter.title,
            session: snapshot.data!,
            onFinished: (_) {},
          );
        }
        return Scaffold(
          appBar: AppBar(title: Text(chapter.title)),
          body: Center(
            child: snapshot.hasError
                ? const Text('复习题读取失败，请稍后再试。')
                : const CircularProgressIndicator(),
          ),
        );
      },
    );
  }
}
