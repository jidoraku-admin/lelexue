import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared/core/stage.dart';
import 'package:shared/core/subject_code.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared/daily_task/daily_task.dart';
import 'package:shared/progress/progress_store.dart';
import 'package:shared/widgets/ui_kit.dart';
import 'package:shared/widgets/lx_ui.dart';
import 'package:shared/widgets/scene_layout.dart';

import 'registry.dart';

/// 今日小任务（S-50-b）。依据 docs/architecture/shared/daily-task.md（S-43-61 已定稿）。
/// hub 只做轮转选科、展示与跳转；完成记录只存本机，不上传、不存学习成绩。

/// 当天一组完成记录（只存本机）。
class DailyTaskRecord {
  const DailyTaskRecord({
    required this.date,
    required this.atMillis,
    required this.subject,
    required this.taskKey,
    required this.learnedNames,
  });

  final String date; // yyyy-MM-dd
  final int atMillis;
  final SubjectCode subject;
  final String taskKey;
  final List<String> learnedNames;

  String encode() => jsonEncode({
    'date': date,
    'at': atMillis,
    'taskKey': taskKey,
    'learned': learnedNames,
  });

  static DailyTaskRecord? decode(SubjectCode subject, String? raw) {
    if (raw == null) return null;
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      return DailyTaskRecord(
        date: m['date'] as String,
        atMillis: m['at'] as int,
        subject: subject,
        taskKey: m['taskKey'] as String,
        learnedNames: [for (final n in m['learned'] as List) n as String],
      );
    } catch (_) {
      return null; // 坏数据当作没有记录，不影响首页。
    }
  }
}

/// 今日任务卡的显示状态。
enum DailyTaskView { loading, loggedOut, hasTask, done, hidden }

String _dateKey(DateTime t) =>
    '${t.year.toString().padLeft(4, '0')}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')}';

class DailyTaskController extends ChangeNotifier {
  DailyTaskController({
    required this.modules,
    required this.storage,
    DateTime Function()? now,
    this.offerTimeout = const Duration(seconds: 2),
  }) : _now = now ?? DateTime.now;

  final List<SubjectModule> modules;
  final ProgressStorage storage;
  final DateTime Function() _now;
  final Duration offerTimeout;

  static const _scope = 'hub.daily-task';

  DailyTaskView view = DailyTaskView.loading;
  DailyTaskOffer? offer;
  DailyTaskRecord? lastDone; // 今天最近完成的一组
  UserId? _user;
  Stage? _stage;
  final Set<SubjectCode> _skipped = {};

  ProgressKey _key(SubjectCode s, UserId u) =>
      ProgressKey(subject: s, userId: u, scope: _scope);

  /// 登录状态或学段变化时调用。[userId] 为 null 表示未登录。
  Future<void> refresh(UserId? userId, Stage? stage) async {
    _user = userId;
    _stage = stage;
    _skipped.clear();
    offer = null;
    lastDone = null;
    if (userId == null) {
      view = DailyTaskView.loggedOut;
      notifyListeners();
      return;
    }
    final today = _dateKey(_now());
    final records = await _loadRecords(userId);
    final todays = records.where((r) => r.date == today).toList()
      ..sort((a, b) => b.atMillis.compareTo(a.atMillis));
    if (todays.isNotEmpty) {
      lastDone = todays.first;
      view = DailyTaskView.done;
      notifyListeners();
      return;
    }
    await _pick(records: records, today: today);
  }

  Future<List<DailyTaskRecord>> _loadRecords(UserId user) async {
    final out = <DailyTaskRecord>[];
    for (final m in modules) {
      try {
        final r = DailyTaskRecord.decode(
          m.code,
          await storage.read(_key(m.code, user)),
        );
        if (r != null) out.add(r);
      } catch (_) {
        // 读取失败当作没有记录。
      }
    }
    return out;
  }

  /// 选科顺序：今天没做过且不是上次学科 → 今天没做过的上次学科 → 全部做过则回到上次学科 → 其余。
  List<SubjectModule> _order(List<DailyTaskRecord> records, String today) {
    final last = records.isEmpty
        ? null
        : (records.toList()..sort((a, b) => b.atMillis.compareTo(a.atMillis)))
              .first
              .subject;
    final doneToday = {
      for (final r in records)
        if (r.date == today) r.subject,
    };
    final cands = modules.where((m) => m.dailyTaskOffer != null).toList();
    bool notDone(SubjectModule m) => !doneToday.contains(m.code);
    return [
      ...cands.where((m) => notDone(m) && m.code != last),
      ...cands.where((m) => notDone(m) && m.code == last),
      ...cands.where((m) => !notDone(m) && m.code == last),
      ...cands.where((m) => !notDone(m) && m.code != last),
    ];
  }

  /// 取一科的任务：超时、报错、范围不合法一律按没有处理。
  Future<DailyTaskOffer?> _fetch(SubjectModule m) async {
    final user = _user;
    if (user == null) return null;
    try {
      final o = await m.dailyTaskOffer!(user, _stage).timeout(offerTimeout);
      if (o == null || o.subject != m.code || !o.isValidFor(_stage)) {
        return null;
      }
      return o;
    } catch (_) {
      return null;
    }
  }

  Future<void> _pick({
    required List<DailyTaskRecord> records,
    required String today,
    SubjectCode? prefer,
  }) async {
    var order = _order(records, today).where((m) => !_skipped.contains(m.code));
    var list = order.toList();
    if (prefer != null) {
      list.sort(
        (a, b) =>
            (a.code == prefer ? 0 : 1).compareTo(b.code == prefer ? 0 : 1),
      );
    }
    for (final m in list) {
      final o = await _fetch(m);
      if (o != null) {
        offer = o;
        view = DailyTaskView.hasTask;
        notifyListeners();
        return;
      }
    }
    offer = null;
    // 今天已有完成记录时保留「今天完成了」；否则五科都没任务，隐藏卡片。
    view = lastDone != null ? DailyTaskView.done : DailyTaskView.hidden;
    notifyListeners();
  }

  /// 「换一科」：不限次数；全部换过后从头再来。
  Future<void> switchSubject() async {
    final user = _user;
    if (user == null) return;
    final current = offer?.subject;
    if (current != null) _skipped.add(current);
    final today = _dateKey(_now());
    final records = await _loadRecords(user);
    final cands = modules.where((m) => m.dailyTaskOffer != null).length;
    if (_skipped.length >= cands) _skipped.clear();
    await _pick(records: records, today: today);
  }

  /// 「再来一组」：优先同一学科，不行则轮转。
  Future<void> another() async {
    final user = _user;
    if (user == null) return;
    _skipped.clear();
    final today = _dateKey(_now());
    final records = await _loadRecords(user);
    await _pick(records: records, today: today, prefer: lastDone?.subject);
  }

  /// 学科回报一组做完：只写本机，然后显示「今天完成了」。
  Future<void> onGroupDone(DailyTaskResult result) async {
    final user = _user;
    if (user == null) return;
    final now = _now();
    final rec = DailyTaskRecord(
      date: _dateKey(now),
      atMillis: now.millisecondsSinceEpoch,
      subject: result.subject,
      taskKey: result.taskKey,
      learnedNames: result.learnedNames,
    );
    try {
      await storage.write(_key(result.subject, user), rec.encode());
    } catch (_) {
      // 写本机失败不影响学习，卡片仍显示完成。
    }
    lastDone = rec;
    offer = null;
    view = DailyTaskView.done;
    notifyListeners();
  }
}

/// 首页今日任务卡：登录状态条之下、学科列表之上。
class DailyTaskCard extends StatelessWidget {
  const DailyTaskCard({
    super.key,
    required this.controller,
    required this.onLogin,
    required this.onStart,
  });

  final DailyTaskController controller;
  final VoidCallback onLogin;

  /// 点「开始」：由首页负责进入学科这一组。
  final void Function(DailyTaskOffer offer) onStart;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        switch (controller.view) {
          case DailyTaskView.loading:
          case DailyTaskView.hidden:
            return const SizedBox.shrink();
          case DailyTaskView.loggedOut:
            return _wrap(
              HubTaskCard(
                state: TaskCardState.signedOut,
                title: '',
                headingKey: const Key('daily-task-logged-out'),
                buttonKey: const Key('daily-task-login'),
                onPressed: onLogin,
              ),
            );
          case DailyTaskView.hasTask:
            final o = controller.offer!;
            return _wrap(
              HubTaskCard(
                state: TaskCardState.available,
                title: o.title,
                minutes: o.estimatedMinutes,
                headingKey: const Key('daily-task-title'),
                buttonKey: const Key('daily-task-start'),
                onPressed: () => onStart(o),
                extra: Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    key: const Key('daily-task-switch'),
                    onPressed: controller.switchSubject,
                    child: const Text('换一科'),
                  ),
                ),
              ),
            );
          case DailyTaskView.done:
            final names = controller.lastDone?.learnedNames ?? const [];
            return _wrap(
              HubTaskCard(
                state: TaskCardState.done,
                title: '',
                headingKey: const Key('daily-task-done'),
                buttonKey: const Key('daily-task-another'),
                onPressed: controller.another,
                extra: names.isEmpty
                    ? null
                    : Text(
                        '学会了：${names.join('、')}',
                        key: const Key('daily-task-learned'),
                      ),
              ),
            );
        }
      },
    );
  }

  Widget _wrap(Widget card) => card;
}

/// 视觉 v2（§5.1）：白卡内「进度环 + 任务说明 + 一个主按钮」，放在问候横幅里。
/// 进度环显示今日已完成/总数（一组即一个任务：0/1 或 1/1）。
class HubTaskCard extends StatelessWidget {
  const HubTaskCard({
    super.key,
    required this.state,
    required this.title,
    required this.onPressed,
    this.minutes = 5,
    this.headingKey,
    this.buttonKey,
    this.extra,
  });

  final TaskCardState state;
  final String title;
  final VoidCallback? onPressed;
  final int minutes;
  final Key? headingKey;
  final Key? buttonKey;
  final Widget? extra;

  @override
  Widget build(BuildContext context) {
    final (heading, button) = switch (state) {
      TaskCardState.available => (title, '继续'),
      TaskCardState.done => ('今天完成了', '再来一组'),
      TaskCardState.signedOut => ('登录后开始今天的小任务', '登录'),
    };
    final done = state == TaskCardState.done;
    final secondary = done;
    final buttonWidget = secondary
        ? LxButton.secondary(
            key: buttonKey,
            label: button,
            onPressed: onPressed,
          )
        : LxButton.primary(key: buttonKey, label: button, onPressed: onPressed);
    final texts = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (state == TaskCardState.available)
          const Text(
            '今日小任务',
            style: TextStyle(fontSize: 14, color: LxColors.textSecondary),
          ),
        Text(
          heading,
          key: headingKey,
          style: const TextStyle(
            fontSize: 20,
            height: 1.25,
            fontWeight: FontWeight.w800,
            color: LxColors.text,
          ),
        ),
        if (state == TaskCardState.available)
          Text(
            '约 $minutes 分钟',
            style: const TextStyle(fontSize: 14, color: LxColors.textSecondary),
          ),
        ?extra,
      ],
    );
    final ring = state == TaskCardState.signedOut
        ? null
        : TaskProgressRing(done: done ? 1 : 0, total: 1);
    return LxCard(
      padding: const EdgeInsets.all(16),
      child: LayoutBuilder(
        builder: (context, c) {
          // 宽卡：环 | 文字 | 按钮 一行；窄卡：环+文字一行，按钮在下全宽。
          if (c.maxWidth >= 440) {
            return Row(
              children: [
                if (ring != null) ...[ring, const SizedBox(width: 16)],
                Expanded(child: texts),
                const SizedBox(width: 16),
                SizedBox(width: 160, child: buttonWidget),
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  if (ring != null) ...[ring, const SizedBox(width: 16)],
                  Expanded(child: texts),
                ],
              ),
              const SizedBox(height: 12),
              buttonWidget,
            ],
          );
        },
      ),
    );
  }
}

/// 今日任务进度环（橙色，静态，不做动画）；用共用 [ProgressRing]。
class TaskProgressRing extends StatelessWidget {
  const TaskProgressRing({
    super.key,
    required this.done,
    required this.total,
    this.size = 64,
  });

  final int done;
  final int total;
  final double size;

  @override
  Widget build(BuildContext context) => ProgressRing(
    done: done,
    total: total,
    size: size,
    color: const Color(0xFFE8650F),
    semanticLabel: '今日任务 $done / $total',
  );
}
