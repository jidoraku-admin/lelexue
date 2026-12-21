/// 论学台与结业论学的通用流程外壳（S-63-d；growth-spine.md §5、§7.3、§7.4）。
/// 组件只接收数据与题目构建函数，不调用接口、不写账本；通过后由调用方上报 unitExam/volumeFinal。
/// 硬条件：不计时、不排名、答错可重来、不扣已得；界面文案不出现被禁用的字样（见测试）。
library lunxue_shell;

import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import 'ui_kit.dart';

/// 一道题：题目内容由各科题库接口提供，外壳只要「怎么画」和「答完回报对错」。
class LunxueItem {
  const LunxueItem({
    required this.id,
    required this.knowledgePointId,
    required this.builder,
  });

  /// 题目 id（来自题库 ItemRef.id）。
  final String id;

  /// 所属知识点，用于结果页「回去温习哪一式」。
  final String knowledgePointId;

  /// 画题；答完调用 onAnswered(是否答对)。同一题只记第一次回报。
  final Widget Function(BuildContext context, ValueChanged<bool> onAnswered)
  builder;
}

/// 过关线：correct >= ceil(total × passRatio)。
int lunxuePassLine(int total, double passRatio) =>
    (total * passRatio - 1e-9).ceil().clamp(0, total);

/// 一次论学的结果。
class LunxueResult {
  const LunxueResult({
    required this.correct,
    required this.total,
    required this.passed,
    required this.wrongKps,
  });
  final int correct;
  final int total;
  final bool passed;

  /// 答错题的知识点（去重，保持出现顺序）；只用于结果页提示，不入账本。
  final List<String> wrongKps;
}

/// 论学流程外壳：先生形象 + 对话气泡 + 逐题作答 + 结果页。
/// 答对：先生「出招」（气泡鼓励）；答错：气泡提示，可继续下一题，整轮不过可「重来」。
class LunxueHall extends StatefulWidget {
  const LunxueHall({
    super.key,
    required this.items,
    required this.passRatio,
    required this.examinerName,
    required this.onFinished,
    this.examinerAvatar,
    this.isFinal = false,
    this.kpNames = const {},
    this.passedReward,
    this.onRetake,
    this.onLeave,
  });

  final List<LunxueItem> items;
  final double passRatio;
  final String examinerName;

  /// 先生形象（原创部件由调用方给）；为空时用首字圆章。
  final Widget? examinerAvatar;

  /// true：结业论学，false：单元论学台。
  final bool isFinal;

  /// 知识点 id → 装备/招式名，用于「回去温习：xx」。
  final Map<String, String> kpNames;

  /// 通过后显示在结果页的奖励区（古籍页、结业文书、装扮等，由调用方组装）。
  final Widget? passedReward;

  /// 整轮结束回调（通过或未通过都回调一次；通过时调用方上报成果）。
  final ValueChanged<LunxueResult> onFinished;

  /// 点「重来」：调用方换题（reseed）后重新构建本组件。
  final VoidCallback? onRetake;
  final VoidCallback? onLeave;

  @override
  State<LunxueHall> createState() => _LunxueHallState();
}

class _LunxueHallState extends State<LunxueHall> {
  int _index = 0;
  int _correct = 0;
  final List<String> _wrong = [];
  bool? _lastRight; // 当前题已答的对错；null=未答
  LunxueResult? _result;

  LunxueItem get _item => widget.items[_index];

  void _answer(bool right) {
    if (_lastRight != null) return; // 只记第一次
    setState(() {
      _lastRight = right;
      if (right) {
        _correct++;
      } else if (!_wrong.contains(_item.knowledgePointId)) {
        _wrong.add(_item.knowledgePointId);
      }
    });
  }

  void _next() {
    if (_index + 1 < widget.items.length) {
      setState(() {
        _index++;
        _lastRight = null;
      });
      return;
    }
    final total = widget.items.length;
    final r = LunxueResult(
      correct: _correct,
      total: total,
      passed: _correct >= lunxuePassLine(total, widget.passRatio),
      wrongKps: List.unmodifiable(_wrong),
    );
    setState(() => _result = r);
    widget.onFinished(r);
  }

  String get _place => widget.isFinal ? '结业论学' : '论学台';

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) {
      return Center(child: Text('$_place还没有题目，先去学一学吧'));
    }
    final r = _result;
    if (r != null) return _buildResult(context, r);
    final total = widget.items.length;
    final bubble = switch (_lastRight) {
      null => '来，我们一起想一想。',
      true => '好招！答对了。',
      false => '没关系，先记下，继续往前。',
    };
    return Padding(
      padding: const EdgeInsets.all(UiTokens.pagePadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '$_place · 第 ${_index + 1} / $total 题',
            style: const TextStyle(fontSize: UiTokens.bodyFont),
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: _index / total,
            minHeight: UiTokens.progressHeight,
          ),
          const SizedBox(height: 12),
          _Examiner(
            name: widget.examinerName,
            avatar: widget.examinerAvatar,
            text: bubble,
          ),
          const SizedBox(height: 12),
          Expanded(
            child: SingleChildScrollView(
              child: KeyedSubtree(
                key: ValueKey(_item.id),
                child: _item.builder(context, _answer),
              ),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: UiTokens.primaryButtonHeight,
            child: FilledButton(
              onPressed: _lastRight == null ? null : _next,
              child: Text(
                _index + 1 < total ? '下一题' : '看结果',
                style: const TextStyle(fontSize: UiTokens.buttonFont),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResult(BuildContext context, LunxueResult r) {
    final review = [for (final kp in r.wrongKps) widget.kpNames[kp] ?? kp];
    return Padding(
      padding: const EdgeInsets.all(UiTokens.pagePadding),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Examiner(
              name: widget.examinerName,
              avatar: widget.examinerAvatar,
              text: r.passed
                  ? (widget.isFinal ? '本册结业，恭喜！' : '这一站过了，真棒！')
                  : '差一点点，回去温习一下，随时再来。',
            ),
            const SizedBox(height: 12),
            Text(
              '答对 ${r.correct} / ${r.total}',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: UiTokens.titleFont),
            ),
            if (!r.passed) ...[
              const SizedBox(height: 8),
              const Text('已得到的都还在，不扣任何东西。', textAlign: TextAlign.center),
              if (review.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    '回去温习：${review.join('、')}',
                    textAlign: TextAlign.center,
                  ),
                ),
            ],
            if (r.passed && widget.passedReward != null) ...[
              const SizedBox(height: 12),
              widget.passedReward!,
            ],
            const SizedBox(height: 16),
            if (!r.passed && widget.onRetake != null)
              SizedBox(
                height: UiTokens.primaryButtonHeight,
                child: FilledButton(
                  onPressed: widget.onRetake,
                  child: const Text('重来一次'),
                ),
              ),
            if (widget.onLeave != null)
              TextButton(onPressed: widget.onLeave, child: const Text('先回去')),
          ],
        ),
      ),
    );
  }
}

class _Examiner extends StatelessWidget {
  const _Examiner({required this.name, required this.text, this.avatar});
  final String name;
  final String text;
  final Widget? avatar;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SizedBox(
        width: 64,
        height: 64,
        child:
            avatar ?? CircleAvatar(child: Text(name.isEmpty ? '师' : name[0])),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF8E7),
            borderRadius: BorderRadius.circular(UiTokens.cardRadius),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
              Text(text),
            ],
          ),
        ),
      ),
    ],
  );
}

/// 结业文书：学府印章 + 形象 + 称号 + 册名 + 日期 + 贺词。
/// 刻意没有姓名字段（0006）；日期由调用方取本机本地日期。
class CertificateCard extends StatelessWidget {
  const CertificateCard({
    super.key,
    required this.sealLabel,
    required this.titleName,
    required this.volumeName,
    required this.date,
    this.avatar,
    this.greeting = '学有所成，继续加油！',
  });

  final String sealLabel;
  final String titleName;
  final String volumeName;
  final DateTime date;
  final Widget? avatar;
  final String greeting;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: const Color(0xFFFFF8E7),
      border: Border.all(color: const Color(0xFFB5832F), width: 2),
      borderRadius: BorderRadius.circular(UiTokens.cardRadius),
    ),
    child: Column(
      children: [
        const Text('结业文书', style: TextStyle(fontSize: UiTokens.titleFont)),
        const SizedBox(height: 8),
        if (avatar != null) SizedBox(width: 96, height: 96, child: avatar),
        Text(titleName, style: const TextStyle(fontSize: 20)),
        Text(volumeName),
        const SizedBox(height: 8),
        Text(greeting),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('${date.year}年${date.month}月${date.day}日'),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFB03A2E),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                sealLabel,
                style: const TextStyle(color: Color(0xFFFFFFFF)),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

/// 古籍页（一单元一页）。
class CodexPageData {
  const CodexPageData({
    required this.pageId,
    required this.title,
    required this.summary,
  });
  final String pageId;
  final String title;
  final List<String> summary;
}

/// 秘籍：把本册古籍页装订起来；缺页显示「待补」，不拒发（§7.3）。
class CodexBookView extends StatelessWidget {
  const CodexBookView({
    super.key,
    required this.title,
    required this.pages,
    required this.ownedPageIds,
  });

  final String title;
  final List<CodexPageData> pages;
  final Set<String> ownedPageIds;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(title, style: const TextStyle(fontSize: UiTokens.titleFont)),
      for (final p in pages)
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: ownedPageIds.contains(p.pageId)
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        p.title,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      for (final s in p.summary) Text('· $s'),
                    ],
                  )
                : Text('${p.title}（待补）'),
          ),
        ),
    ],
  );
}

/// 把包在 [RepaintBoundary]（key 为 [boundaryKey]）里的文书截成 PNG 字节，供保存/分享。
/// 只在内存里生成，不写盘、不联网；文书本身没有姓名字段（0006）。
Future<Uint8List?> captureCertificatePng(
  GlobalKey boundaryKey, {
  double pixelRatio = 2,
}) async {
  final ro = boundaryKey.currentContext?.findRenderObject();
  if (ro is! RenderRepaintBoundary) return null;
  final image = await ro.toImage(pixelRatio: pixelRatio);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  return data?.buffer.asUint8List();
}

/// 带「保存 / 分享」按钮的结业文书。截图交给调用方的回调落地（法务复核前仅内测，
/// 调用方可不传回调，此时对应按钮不显示）。
class ShareableCertificate extends StatefulWidget {
  const ShareableCertificate({
    super.key,
    required this.certificate,
    this.onSave,
    this.onShare,
  });

  final CertificateCard certificate;
  final ValueChanged<Uint8List>? onSave;
  final ValueChanged<Uint8List>? onShare;

  @override
  State<ShareableCertificate> createState() => _ShareableCertificateState();
}

class _ShareableCertificateState extends State<ShareableCertificate> {
  final GlobalKey _key = GlobalKey();

  Future<void> _run(ValueChanged<Uint8List> cb) async {
    final png = await captureCertificatePng(_key);
    if (png != null) cb(png);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      RepaintBoundary(key: _key, child: widget.certificate),
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (widget.onSave != null)
            TextButton(
              onPressed: () => _run(widget.onSave!),
              child: const Text('保存文书'),
            ),
          if (widget.onShare != null)
            TextButton(
              onPressed: () => _run(widget.onShare!),
              child: const Text('分享文书'),
            ),
        ],
      ),
    ],
  );
}

/// 专属装扮发放卡：结业通过后展示新得的一件装扮（预览由调用方用 AvatarView 给）。
class ExclusiveOutfitCard extends StatelessWidget {
  const ExclusiveOutfitCard({
    super.key,
    required this.outfitName,
    required this.preview,
    this.onWear,
  });

  final String outfitName;
  final Widget preview;

  /// 点「穿上」；不传则不显示按钮。
  final VoidCallback? onWear;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          SizedBox(width: 72, height: 96, child: FittedBox(child: preview)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('获得专属装扮'),
                Text(
                  outfitName,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
          if (onWear != null)
            TextButton(onPressed: onWear, child: const Text('穿上')),
        ],
      ),
    ),
  );
}
