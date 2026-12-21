// 复习入口加载器（PH-IN-3、PH-IN-5）：读取某一章复习题库，生成复习卡后进入 [ReviewPage]。
// PH-IN-5：接入 PhysicsReviewBook（PH-113-a）。有 storage 时读取调度簿，今日到期的本章知识点
// 优先出题；本章无到期点时仍按本章全部知识点练习。完成后回写调度并保存。每次 3 点 × 每点 2 题。
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';
import 'package:shared/spaced_review/spaced_review.dart';

import '../core/catalog.dart';
import '../data/knowledge_points.dart';
import '../data/question_bank.dart';
import 'review_page.dart';
import 'review_schedule_book.dart';
import 'review_session.dart';
import 'review_texts.dart';

/// 各章复习入口：标题、题库文件、单元码（知识点名称从知识点表按单元读取）。
class ReviewChapter {
  const ReviewChapter(this.title, this.asset, this.unit);

  final String title;
  final String asset;
  final String unit;
}

/// 各章复习入口：标题读目录（reviewTitle），题库文件按章号取。
List<ReviewChapter> get reviewChapters {
  final catalog = PhysicsCatalog.current;
  final assets = <String>[
    ch01ReviewAsset,
    ch02ReviewAsset,
    ch03ReviewAsset,
    ch04ReviewAsset,
    ch05ReviewAsset,
    ch06ReviewAsset,
  ];
  return <ReviewChapter>[
    for (var i = 0; i < assets.length; i++)
      ReviewChapter(catalog.unit(i + 1).reviewTitle, assets[i], catalog.unit(i + 1).code),
  ];
}

/// 复习调度簿的持久化（scope 固定 review-book；读写失败时退回空簿，不影响复习）。
class ReviewBookRepository {
  ReviewBookRepository(this._storage, {required this.userId});

  final ProgressStorage _storage;
  final UserId userId;

  ProgressKey get _key =>
      ProgressKey(subject: SubjectCode.physics, userId: userId, scope: 'review-book');

  Future<PhysicsReviewBook> load() async {
    try {
      final raw = await _storage.read(_key);
      if (raw != null) return PhysicsReviewBook.fromJson(raw);
    } catch (_) {}
    return PhysicsReviewBook();
  }

  Future<void> save(PhysicsReviewBook book) async {
    try {
      await _storage.write(_key, book.toJson());
    } catch (_) {}
  }
}

/// 把一次复习的结果写回调度簿：已登记的记一次复习，未登记的从今天起登记。
void applyReviewResults(
    PhysicsReviewBook book, List<ReviewCardResult> results, DateTime today) {
  for (final r in results) {
    if (book.scheduleOf(r.knowledgePointId) == null) {
      book.registerMastered(r.knowledgePointId, today);
    } else {
      book.recordReview(
        knowledgePointId: r.knowledgePointId,
        correct: r.correct,
        total: r.total,
        today: today,
      );
    }
  }
}

class ReviewLoader extends StatelessWidget {
  const ReviewLoader({
    super.key,
    required this.chapter,
    this.storage,
    this.userId,
    this.clock = DateTime.now,
  });

  final ReviewChapter chapter;
  final ProgressStorage? storage;
  final UserId? userId;
  final DateTime Function() clock;

  ReviewBookRepository? get _repo => (storage == null || userId == null)
      ? null
      : ReviewBookRepository(storage!, userId: userId!);

  Future<ReviewSession> _load(BuildContext context) async {
    final bundle = DefaultAssetBundle.of(context);
    final text = await bundle.loadString(chapter.asset);
    final bank = const QuestionBankLoader().parse(text);
    final table = await KnowledgePointRepository(bundle).load();
    final names = table.namesOf(chapter.unit);
    var ids = names.keys.toList();
    final repo = _repo;
    if (repo != null) {
      final book = await repo.load();
      final due = book
          .planToday(clock())
          .knowledgePointIds
          .where(names.containsKey)
          .toList();
      if (due.isNotEmpty) ids = due;
    }
    return ReviewSelector(bank, names: names)
        .build(DailyReviewPlan(knowledgePointIds: ids, overflow: 0));
  }

  Future<void> _finish(List<ReviewCardResult> results) async {
    final repo = _repo;
    if (repo == null) return;
    final book = await repo.load();
    applyReviewResults(book, results, clock());
    await repo.save(book);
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
            onFinished: _finish,
          );
        }
        return LessonScaffold(
          subject: 'physics',
          title: chapter.title,
          phase: 1,
          onClose: () => Navigator.of(context).maybePop(),
          body: Center(
            child: snapshot.hasError
                ? FutureBuilder<ReviewTexts>(
                    future: loadReviewTexts(),
                    builder: (context, t) =>
                        Text(t.hasData ? t.data!['loadFailed'] : ''),
                  )
                : const CircularProgressIndicator(),
          ),
        );
      },
    );
  }
}
