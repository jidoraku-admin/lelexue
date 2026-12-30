/// 成长主线·形象与束带界面（S-63-b；docs/architecture/shared/growth-spine.md 第 8 节）。
/// 组件只接收数据，不调用接口、不计算段位；全部用代码绘制的原创矢量，无照片、无真实姓名（0006）。
/// 无循环动画（0043）。部件库是数据（[kDefaultAvatarParts]），各科可追加部件。
library growth_avatar;

import 'package:material_ui/material_ui.dart';

import 'lx_ui.dart';
import 'mascot.dart';

/// 形象画布逻辑尺寸（第 8.3 节：512×768 竖版）。
const Size kAvatarCanvas = Size(512, 768);

/// 部件类别（第 8.2 节）。同类别只选一个，accessory 最多 3 个。
enum AvatarCategory { face, hair, hairColor, skin, outfit, accessory }

/// 部件造型（代码绘制用的稳定 id，不是素材路径）。
enum AvatarShape {
  roundFace,
  ovalFace,
  shortHair,
  longHair,
  bunHair,
  plain, // 颜色类（hairColor、skin）无造型
  scholarRobe,
  brightRobe,
  scrollBand,
}

/// 一个形象部件。`color` 用于颜色类部件与造型着色。
class AvatarPartDef {
  const AvatarPartDef({
    required this.partId,
    required this.category,
    required this.name,
    this.shape = AvatarShape.plain,
    this.color,
    this.isDefault = true,
  });

  final String partId;
  final AvatarCategory category;
  final String name;
  final AvatarShape shape;
  final Color? color;

  /// 人人有（unlock.type == default）；其余由账本决定是否已得，组件不判断。
  final bool isDefault;
}

/// 首批 16 件部件（face2、hair3、hairColor4、skin4、outfit2、accessory1）。
const List<AvatarPartDef> kDefaultAvatarParts = [
  AvatarPartDef(
    partId: 'avatar.face.01',
    category: AvatarCategory.face,
    name: '圆脸',
    shape: AvatarShape.roundFace,
  ),
  AvatarPartDef(
    partId: 'avatar.face.02',
    category: AvatarCategory.face,
    name: '鹅蛋脸',
    shape: AvatarShape.ovalFace,
  ),
  AvatarPartDef(
    partId: 'avatar.hair.01',
    category: AvatarCategory.hair,
    name: '短发',
    shape: AvatarShape.shortHair,
  ),
  AvatarPartDef(
    partId: 'avatar.hair.02',
    category: AvatarCategory.hair,
    name: '长发',
    shape: AvatarShape.longHair,
  ),
  AvatarPartDef(
    partId: 'avatar.hair.03',
    category: AvatarCategory.hair,
    name: '发髻',
    shape: AvatarShape.bunHair,
  ),
  AvatarPartDef(
    partId: 'avatar.haircolor.01',
    category: AvatarCategory.hairColor,
    name: '墨黑',
    color: Color(0xFF2B2B33),
  ),
  AvatarPartDef(
    partId: 'avatar.haircolor.02',
    category: AvatarCategory.hairColor,
    name: '栗棕',
    color: Color(0xFF6B4528),
  ),
  AvatarPartDef(
    partId: 'avatar.haircolor.03',
    category: AvatarCategory.hairColor,
    name: '深灰蓝',
    color: Color(0xFF3F4F6E),
  ),
  AvatarPartDef(
    partId: 'avatar.haircolor.04',
    category: AvatarCategory.hairColor,
    name: '暖金',
    color: Color(0xFFB98B2E),
  ),
  AvatarPartDef(
    partId: 'avatar.skin.01',
    category: AvatarCategory.skin,
    name: '浅肤',
    color: Color(0xFFFBE0C8),
  ),
  AvatarPartDef(
    partId: 'avatar.skin.02',
    category: AvatarCategory.skin,
    name: '暖肤',
    color: Color(0xFFF1C9A0),
  ),
  AvatarPartDef(
    partId: 'avatar.skin.03',
    category: AvatarCategory.skin,
    name: '麦色',
    color: Color(0xFFD9A06F),
  ),
  AvatarPartDef(
    partId: 'avatar.skin.04',
    category: AvatarCategory.skin,
    name: '深肤',
    color: Color(0xFF9C6B45),
  ),
  AvatarPartDef(
    partId: 'avatar.outfit.01',
    category: AvatarCategory.outfit,
    name: '学子衫',
    shape: AvatarShape.scholarRobe,
    color: Color(0xFF4B7BEC),
  ),
  AvatarPartDef(
    partId: 'avatar.outfit.math.g3a',
    category: AvatarCategory.outfit,
    name: '观象学子衫',
    shape: AvatarShape.brightRobe,
    color: Color(0xFF0E9F87),
    isDefault: false,
  ),
  AvatarPartDef(
    partId: 'avatar.acc.01',
    category: AvatarCategory.accessory,
    name: '书卷头饰',
    shape: AvatarShape.scrollBand,
    color: Color(0xFFE8650F),
  ),
];

/// 形象选择：每类别选了哪个 partId（只存 id，不存个人信息）。
class AvatarSelection {
  const AvatarSelection({this.chosen = const {}, this.accessories = const []});

  final Map<AvatarCategory, String> chosen;

  /// 配饰可多选，最多 [maxAccessories] 个。
  final List<String> accessories;

  static const int maxAccessories = 3;

  /// 设置某类别（不可变更新）。
  AvatarSelection choose(AvatarCategory c, String partId) =>
      AvatarSelection(chosen: {...chosen, c: partId}, accessories: accessories);
}

/// 把选择解析成实际要画的部件：缺失、被删除或类别不符的 partId 回退到该类别第一个默认部件，
/// 不报错（第 8.4 节）。
class ResolvedAvatar {
  ResolvedAvatar._(this.byCategory, this.accessories);

  final Map<AvatarCategory, AvatarPartDef?> byCategory;
  final List<AvatarPartDef> accessories;

  factory ResolvedAvatar.of(AvatarSelection sel, List<AvatarPartDef> parts) {
    AvatarPartDef? find(AvatarCategory c, String? id) {
      for (final p in parts) {
        if (p.category == c && p.partId == id) return p;
      }
      return null;
    }

    AvatarPartDef? fallback(AvatarCategory c) {
      for (final p in parts) {
        if (p.category == c && p.isDefault) return p;
      }
      return null;
    }

    final by = <AvatarCategory, AvatarPartDef?>{};
    for (final c in AvatarCategory.values) {
      if (c == AvatarCategory.accessory) continue;
      by[c] = find(c, sel.chosen[c]) ?? fallback(c);
    }
    final acc = <AvatarPartDef>[];
    for (final id in sel.accessories) {
      final p = find(AvatarCategory.accessory, id);
      if (p != null &&
          !acc.contains(p) &&
          acc.length < AvatarSelection.maxAccessories)
        acc.add(p);
    }
    return ResolvedAvatar._(by, acc);
  }
}

/// 束带规格：颜色 + 细纹数（第 8.1 节：超出色阶后沿用最后一色并加细纹）。
class BeltSpec {
  const BeltSpec({required this.color, this.stripes = 0, required this.label});

  final Color color;
  final int stripes;

  /// 读屏与文字展示，如「素布带」。
  final String label;

  /// 第 n 段（从 1 起）：色 = ramp[min(n,len)-1]；超出时加 floor((n-len)/len) 道细纹。
  factory BeltSpec.forSegment({
    required List<Color> ramp,
    required int segment,
    required String label,
  }) {
    assert(ramp.isNotEmpty, 'ramp 不能为空');
    assert(segment >= 1, 'segment 从 1 起');
    final len = ramp.length;
    final idx = (segment < len ? segment : len) - 1;
    final stripes = segment > len ? (segment - len) ~/ len : 0;
    return BeltSpec(color: ramp[idx], stripes: stripes, label: label);
  }
}

/// 形象：按 512×768 逻辑画布缩放绘制，乐乐永远在场（companion）。
class AvatarView extends StatelessWidget {
  const AvatarView({
    super.key,
    required this.selection,
    this.parts = kDefaultAvatarParts,
    this.belt,
    this.height = 240,
    this.showCompanion = true,
  });

  final AvatarSelection selection;
  final List<AvatarPartDef> parts;
  final BeltSpec? belt;
  final double height;
  final bool showCompanion;

  @override
  Widget build(BuildContext context) {
    final width = height * kAvatarCanvas.width / kAvatarCanvas.height;
    final resolved = ResolvedAvatar.of(selection, parts);
    return Semantics(
      label: belt == null ? '我的形象' : '我的形象，佩戴${belt!.label}',
      child: SizedBox(
        width: width,
        height: height,
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(painter: _AvatarPainter(resolved, belt)),
            ),
            if (showCompanion)
              Positioned(
                right: 0,
                bottom: 0,
                child: Mascot(
                  MascotPose.happy,
                  size: height * 120 / kAvatarCanvas.height,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _AvatarPainter extends CustomPainter {
  _AvatarPainter(this.a, this.belt);

  final ResolvedAvatar a;
  final BeltSpec? belt;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(
      size.width / kAvatarCanvas.width,
      size.height / kAvatarCanvas.height,
    );
    final skin = Paint()
      ..color =
          a.byCategory[AvatarCategory.skin]?.color ?? const Color(0xFFF1C9A0);
    final hairP = Paint()
      ..color =
          a.byCategory[AvatarCategory.hairColor]?.color ??
          const Color(0xFF2B2B33);
    const head = Offset(256, 220);

    final outfit = a.byCategory[AvatarCategory.outfit];
    final outfitP = Paint()..color = outfit?.color ?? const Color(0xFF4B7BEC);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(126, 340, 260, 300),
        const Radius.circular(48),
      ),
      outfitP,
    );
    if (outfit?.shape == AvatarShape.brightRobe) {
      canvas.drawRect(
        const Rect.fromLTWH(246, 340, 20, 300),
        Paint()..color = const Color(0x55FFFFFF),
      );
    }
    canvas.drawRect(const Rect.fromLTWH(236, 310, 40, 40), skin);
    final face = a.byCategory[AvatarCategory.face];
    final oval = face?.shape == AvatarShape.ovalFace;
    final faceRect = Rect.fromCenter(
      center: head,
      width: oval ? 180 : 210,
      height: oval ? 230 : 200,
    );
    final hair = a.byCategory[AvatarCategory.hair];
    if (hair?.shape == AvatarShape.longHair) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          faceRect.inflate(22).translate(0, 40),
          const Radius.circular(70),
        ),
        hairP,
      );
    }
    canvas.drawOval(faceRect, skin);
    final ink = Paint()..color = const Color(0xFF1F2A44);
    canvas.drawCircle(head.translate(-40, 10), 10, ink);
    canvas.drawCircle(head.translate(40, 10), 10, ink);
    canvas.drawArc(
      Rect.fromCenter(center: head.translate(0, 50), width: 50, height: 30),
      0.2,
      2.7,
      false,
      Paint()
        ..color = const Color(0xFF1F2A44)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round,
    );
    switch (hair?.shape) {
      case AvatarShape.bunHair:
        canvas.drawCircle(head.translate(0, -125), 40, hairP);
        canvas.drawArc(faceRect.inflate(8), 3.14, 3.14, true, hairP);
      case AvatarShape.shortHair:
      case AvatarShape.longHair:
        canvas.drawArc(faceRect.inflate(10), 3.14, 3.14, true, hairP);
      default:
        break;
    }
    for (final acc in a.accessories) {
      if (acc.shape == AvatarShape.scrollBand) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: head.translate(0, -85),
              width: 150,
              height: 22,
            ),
            const Radius.circular(11),
          ),
          Paint()..color = acc.color ?? LxColors.brandStart,
        );
      }
    }
    final b = belt;
    if (b != null) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(116, 452, 280, 36),
          const Radius.circular(8),
        ),
        Paint()..color = b.color,
      );
      final line = Paint()
        ..color = const Color(0x66FFFFFF)
        ..strokeWidth = 3;
      for (var i = 0; i < b.stripes; i++) {
        final x = 150.0 + i * 14;
        canvas.drawLine(Offset(x, 456), Offset(x, 484), line);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_AvatarPainter old) => old.a != a || old.belt != belt;
}

/// 束带展示（带文字，不只靠颜色）。
class BeltView extends StatelessWidget {
  const BeltView({super.key, required this.belt, this.width = 120});

  final BeltSpec belt;
  final double width;

  @override
  Widget build(BuildContext context) => Semantics(
    label: belt.stripes > 0 ? '${belt.label}，${belt.stripes}道细纹' : belt.label,
    excludeSemantics: true,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: width,
          height: 28,
          decoration: BoxDecoration(
            color: belt.color,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: LxColors.outline, width: 1.5),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < belt.stripes; i++)
                Container(
                  width: 3,
                  height: 20,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  color: const Color(0x99FFFFFF),
                ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Text(
          belt.label,
          style: const TextStyle(
            fontSize: 14,
            color: LxColors.text,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ),
  );
}

/// 五科综合段位条的一项：某科的称号与段数（来自账本，组件不计算）。
class SubjectRankEntry {
  const SubjectRankEntry({
    required this.subject,
    required this.subjectName,
    this.titleName,
    this.segment = 0,
  });

  final String subject; // english/math/chinese/physics/chemistry
  final String subjectName;

  /// 称号（童生、秀才等）；0 段时为 null，显示「入学」。
  final String? titleName;
  final int segment;
}

/// 首页五科综合段位条：每科一格，如「秀才·四段」或「入学」。不排名、不比较（0081）。
class RankStrip extends StatelessWidget {
  const RankStrip({super.key, required this.entries, this.onTap});

  final List<SubjectRankEntry> entries;
  final void Function(String subject)? onTap;

  static const List<String> _num = [
    '零',
    '一',
    '二',
    '三',
    '四',
    '五',
    '六',
    '七',
    '八',
    '九',
    '十',
  ];

  static String segmentText(int n) =>
      n >= 0 && n < _num.length ? '${_num[n]}段' : '$n段';

  static String rankText(SubjectRankEntry e) =>
      e.titleName == null || e.segment < 1
      ? '入学'
      : '${e.titleName}·${segmentText(e.segment)}';

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final e in entries)
        Semantics(
          button: onTap != null,
          label: '${e.subjectName}，${rankText(e)}',
          excludeSemantics: true,
          child: GestureDetector(
            onTap: onTap == null ? null : () => onTap!(e.subject),
            child: Container(
              constraints: const BoxConstraints(minWidth: 88, minHeight: 56),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: LxColors.subjectTint(e.subject),
                borderRadius: BorderRadius.circular(LxTheme.cardRadius),
                border: Border.all(
                  color: LxColors.subjectColor(e.subject),
                  width: 1.5,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    e.subjectName,
                    style: const TextStyle(
                      fontSize: 14,
                      color: LxColors.textSecondary,
                    ),
                  ),
                  Text(
                    rankText(e),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: LxColors.text,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
    ],
  );
}

/// 升段「入学」仪式：静态展示新段位 + 束带 + 乐乐，一个按钮收下。无计时、无动画（0043）。
class PromotionCeremony extends StatelessWidget {
  const PromotionCeremony({
    super.key,
    required this.entry,
    required this.belt,
    required this.onDone,
    this.academyName,
    this.doneLabel = '收下',
  });

  final SubjectRankEntry entry;
  final BeltSpec belt;
  final String? academyName;
  final String doneLabel;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(24),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Mascot(MascotPose.happy, size: 120),
        const SizedBox(height: 12),
        Text(
          academyName == null ? '入学啦！' : '入学$academyName！',
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: LxColors.text,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          '${entry.subjectName} ${RankStrip.rankText(entry)}',
          style: const TextStyle(fontSize: 20, color: LxColors.text),
        ),
        const SizedBox(height: 16),
        BeltView(belt: belt),
        const SizedBox(height: 24),
        LxButton.primary(label: doneLabel, onPressed: onDone),
      ],
    ),
  );
}
