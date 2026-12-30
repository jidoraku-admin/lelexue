// 「动一动」分帧演示的数据（MA-140）：按 lessonId 换数据，模板见 demo_frames.dart。
// 内容只用课本例题的数，不增加课外内容。
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show LxColors;

import 'demo_frames.dart';
import 'demo_frames_fraction.dart';

const _hi = LxColors.brandStart;
const _ok = LxColors.correct;
const _blue = Color(0xFFCFE3FF);
const _gray = LxColors.textSecondary;

// ---- 竖式模板：top × mult，按帧显示积的各位、进位和当前列 ----
double _colX(int col) => 200.0 - col * 36;

List<DemoShape> _vertBase(String top, String mult) => [
  for (var i = 0; i < top.length; i++)
    DemoShape.text(_colX(top.length - 1 - i), 28, top[i], size: 26),
  DemoShape.text(_colX(top.length - 1) - 40, 62, '×', size: 26),
  DemoShape.text(_colX(0), 62, mult, size: 26),
  const DemoShape.line(60, 100, 230, 100),
];

/// result：列号（0 为个位）→ 已写出的积的数字；carry：列号 → 进到该列的数；hot：当前列。
DemoFrame _vf(
  String top,
  String mult,
  String caption, {
  Map<int, String> result = const {},
  Map<int, String> carry = const {},
  int? hot,
}) => DemoFrame(caption, [
  ..._vertBase(top, mult),
  if (hot != null) DemoShape.box(_colX(hot) - 8, 20, 34, 76, color: _hi),
  for (final e in carry.entries)
    DemoShape.text(_colX(e.key) + 6, 4, e.value, size: 15, color: _hi),
  for (final e in result.entries)
    DemoShape.text(_colX(e.key), 108, e.value, size: 26, color: _ok),
]);

// ---- 算式模板：一行一个算式，每个字符串分成词（数、符号）排开 ----
List<DemoShape> _expr(double y, List<String> tokens, {double x0 = 24}) => [
  for (var i = 0; i < tokens.length; i++)
    DemoShape.text(x0 + i * 38, y, tokens[i], size: 24),
];

DemoShape _exprBox(
  double y,
  int from,
  int to, {
  double x0 = 24,
  String? label,
}) => DemoShape.box(
  x0 + from * 38 - 4,
  y - 4,
  (to - from + 1) * 38 - 2,
  36,
  color: _hi,
  label: label,
);

// ---- 流程图（4-7）：四个方框用箭头连起来，当前一步高亮 ----
DemoFrame _flow(int hot, String caption) {
  const names = ['数位对齐', '从个位乘起', '满几十向前进几', '写出积'];
  return DemoFrame(caption, [
    for (var i = 0; i < 4; i++)
      DemoShape.rect(
        10 + i * 72,
        50,
        62,
        64,
        label: names[i].length > 4
            ? '${names[i].substring(0, 4)}\n${names[i].substring(4)}'
            : names[i],
        color: i == hot ? const Color(0xFFFFC83D) : const Color(0xFFEEF1F8),
        size: 13,
      ),
    for (var i = 0; i < 3; i++)
      DemoShape.line(72 + i * 72, 82, 82 + i * 72, 82, arrowEnd: true),
  ]);
}

/// 有分帧演示数据的课（lessonId → 帧列表）。
final Map<String, List<DemoFrame>> demoFramesByLesson = {
  // 2-3 含小括号：给加法套上小括号，先算括号里的
  'math.g3.v1.u02.l03': [
    DemoFrame('没有括号：30 − 12 + 8，从左往右，先算 30 − 12，得 26。', [
      ..._expr(40, ['30', '−', '12', '+', '8', '=', '26']),
      _exprBox(40, 0, 2),
    ]),
    DemoFrame('想让加法先算：给 12 + 8 套上小括号。', [
      ..._expr(40, ['30', '−', '(12', '+', '8)']),
      _exprBox(40, 2, 4),
    ]),
    DemoFrame('有小括号，先算括号里的：12 + 8 = 20。', [
      ..._expr(40, ['30', '−', '(12', '+', '8)', '=', '30', '−', '20']),
      _exprBox(40, 2, 4),
    ]),
    DemoFrame('再算 30 − 20 = 10。顺序一变，结果也变了（26 和 10）。', [
      ..._expr(40, ['30', '−', '20', '=', '10']),
      DemoShape.text(24, 100, '没有括号是 26，有括号是 10', size: 18, color: _hi),
    ]),
  ],
  // 2-7 整理和复习：三种算式先算的位置
  'math.g3.v1.u02.l07': [
    DemoFrame('三种算式，先想一想各先算哪一部分。', [
      ..._expr(14, ['36', '−', '12', '+', '8']),
      ..._expr(62, ['5', '×', '4', '+', '3']),
      ..._expr(110, ['30', '−', '(12', '+', '8)']),
    ]),
    DemoFrame('只有加减：从左往右，先算 36 − 12。', [
      ..._expr(14, ['36', '−', '12', '+', '8']),
      ..._expr(62, ['5', '×', '4', '+', '3']),
      ..._expr(110, ['30', '−', '(12', '+', '8)']),
      _exprBox(14, 0, 2),
    ]),
    DemoFrame('既有乘除又有加减：先算乘法 5 × 4。', [
      ..._expr(14, ['36', '−', '12', '+', '8']),
      ..._expr(62, ['5', '×', '4', '+', '3']),
      ..._expr(110, ['30', '−', '(12', '+', '8)']),
      _exprBox(14, 0, 2),
      _exprBox(62, 0, 2),
    ]),
    DemoFrame('有小括号：先算括号里的 12 + 8。', [
      ..._expr(14, ['36', '−', '12', '+', '8']),
      ..._expr(62, ['5', '×', '4', '+', '3']),
      ..._expr(110, ['30', '−', '(12', '+', '8)']),
      _exprBox(14, 0, 2),
      _exprBox(62, 0, 2),
      _exprBox(110, 2, 4),
    ]),
  ],
  // 4-1 口算乘法：2 个十摆 3 份
  'math.g3.v1.u04.l01': [
    for (var n = 1; n <= 3; n++)
      DemoFrame(
        n < 3
            ? '把 2 个十摆 $n 份，一共 ${2 * n} 个十。'
            : '把 2 个十摆 3 份，一共 6 个十，6 个十就是 60。',
        [
          for (var g = 0; g < n; g++)
            for (var r = 0; r < 2; r++)
              DemoShape.rect(30 + g * 90 + r * 24.0, 20, 18, 90, color: _blue),
          for (var g = 0; g < n; g++)
            DemoShape.text(34 + g * 90, 120, '2 个十', size: 16),
          if (n == 3)
            DemoShape.text(30, 144, '20 × 3 = 60', size: 20, color: _hi),
        ],
      ),
  ],
  // 4-2 笔算乘法（不进位）：23 × 3
  'math.g3.v1.u04.l02': [
    _vf('23', '3', '数位对齐，从个位乘起。', hot: 0),
    _vf('23', '3', '个位：3 × 3 = 9，9 写在个位下面。', result: {0: '9'}, hot: 0),
    _vf('23', '3', '十位：2 × 3 = 6，6 写在十位下面。', result: {0: '9', 1: '6'}, hot: 1),
    _vf('23', '3', '积是 69，每一位都没有满十，不用进位。', result: {0: '9', 1: '6'}),
  ],
  // 4-3 笔算乘法（进位）：36 × 2
  'math.g3.v1.u04.l03': [
    _vf('36', '2', '数位对齐，从个位乘起。', hot: 0),
    _vf(
      '36',
      '2',
      '个位：6 × 2 = 12，满十了，写 2，向十位进 1。',
      result: {0: '2'},
      carry: {1: '1'},
      hot: 0,
    ),
    _vf(
      '36',
      '2',
      '十位：3 × 2 = 6，再加进来的 1，是 7，写在十位。',
      result: {0: '2', 1: '7'},
      carry: {1: '1'},
      hot: 1,
    ),
    _vf('36', '2', '积是 72。', result: {0: '2', 1: '7'}),
  ],
  // 4-4 笔算乘法（连续进位）：48 × 6
  'math.g3.v1.u04.l04': [
    _vf('48', '6', '数位对齐，从个位乘起。', hot: 0),
    _vf(
      '48',
      '6',
      '个位：8 × 6 = 48，写 8，向十位进 4。',
      result: {0: '8'},
      carry: {1: '4'},
      hot: 0,
    ),
    _vf(
      '48',
      '6',
      '十位：4 × 6 = 24，加进来的 4 是 28，写 8，向百位进 2。',
      result: {0: '8', 1: '8'},
      carry: {1: '4', 2: '2'},
      hot: 1,
    ),
    _vf(
      '48',
      '6',
      '百位没有数可乘，直接写进来的 2。积是 288。',
      result: {0: '8', 1: '8', 2: '2'},
      carry: {2: '2'},
      hot: 2,
    ),
  ],
  // 4-5 0 的乘法：305 × 3
  'math.g3.v1.u04.l05': [
    _vf('305', '3', '数位对齐，从个位乘起。', hot: 0),
    _vf(
      '305',
      '3',
      '个位：5 × 3 = 15，写 5，向十位进 1。',
      result: {0: '5'},
      carry: {1: '1'},
      hot: 0,
    ),
    _vf(
      '305',
      '3',
      '十位：0 乘 3 得 0，再加进来的 1，是 1，写在十位，这个 1 不能漏。',
      result: {0: '5', 1: '1'},
      carry: {1: '1'},
      hot: 1,
    ),
    _vf(
      '305',
      '3',
      '百位：3 × 3 = 9。积是 915。',
      result: {0: '5', 1: '1', 2: '9'},
      hot: 2,
    ),
  ],
  // 4-6 乘法估算：29 × 4
  'math.g3.v1.u04.l06': [
    DemoFrame('4 盒饼干，每盒 29 块，大约有多少块？', [
      for (var i = 0; i < 4; i++)
        DemoShape.rect(20 + i * 68, 30, 58, 50, label: '29 块', color: _blue),
    ]),
    DemoFrame('估算：把 29 看作接近的整十数 30。', [
      for (var i = 0; i < 4; i++)
        DemoShape.rect(
          20 + i * 68,
          30,
          58,
          50,
          label: '30 块',
          color: const Color(0xFFFFE3A8),
        ),
      DemoShape.text(20, 100, '29 ≈ 30', size: 22, color: _hi),
    ]),
    DemoFrame('再口算：30 × 4 = 120。', [
      for (var i = 0; i < 4; i++)
        DemoShape.rect(
          20 + i * 68,
          30,
          58,
          50,
          label: '30 块',
          color: const Color(0xFFFFE3A8),
        ),
      DemoShape.text(20, 100, '30 × 4 = 120', size: 22, color: _hi),
    ]),
    DemoFrame('所以 29 × 4 ≈ 120，大约 120 块（准确数是 116）。', [
      DemoShape.text(20, 40, '29 × 4 ≈ 120', size: 28, color: _hi),
      DemoShape.text(20, 90, '用「≈」表示大约', size: 18),
    ]),
  ],
  // 4-7 整理和复习：乘法流程图
  'math.g3.v1.u04.l07': [
    _flow(0, '第一步：数位对齐，个位对个位。'),
    _flow(1, '第二步：从个位乘起，一位一位往前乘。'),
    _flow(2, '第三步：哪一位乘得满十，就向前一位进几，别忘了加上。'),
    _flow(3, '第四步：写出积。'),
  ],
  // 4-8 数字编码：给储物柜编号
  'math.g3.v1.u04.l08': [
    DemoFrame('一个储物柜号码：2107，每一位都有规定的意思。', [
      DemoShape.text(60, 50, '2  1  0  7', size: 40),
    ]),
    DemoFrame('第 1 位表示楼层：2 就是 2 楼。', [
      DemoShape.text(60, 50, '2  1  0  7', size: 40),
      const DemoShape.box(54, 44, 40, 56, label: '楼层'),
    ]),
    DemoFrame('第 2 位表示左右：1 表示左边。', [
      DemoShape.text(60, 50, '2  1  0  7', size: 40),
      const DemoShape.box(100, 44, 40, 56, label: '左右'),
    ]),
    DemoFrame('后两位是柜子的序号：07 就是第 7 个。', [
      DemoShape.text(60, 50, '2  1  0  7', size: 40),
      const DemoShape.box(146, 44, 84, 56, label: '序号'),
    ]),
    DemoFrame('换一组自己的编码，比如 1215：先想好每一位的意思，别人才看得懂。', [
      DemoShape.text(60, 50, '1  2  1  5', size: 40, color: _gray),
      const DemoShape.box(54, 44, 40, 56, label: '楼层'),
      const DemoShape.box(100, 44, 40, 56, label: '左右'),
      const DemoShape.box(146, 44, 84, 56, label: '序号'),
    ]),
  ],
  // 5-1 线段、射线、直线
  'math.g3.v1.u05.l01': [
    DemoFrame('线段：有 2 个端点，可以量出长度。', [
      const DemoShape.line(
        60,
        80,
        240,
        80,
        dotStart: true,
        dotEnd: true,
        label: '线段',
      ),
    ]),
    DemoFrame('射线：只有 1 个端点，向一端无限延伸。', [
      const DemoShape.line(
        60,
        80,
        270,
        80,
        dotStart: true,
        arrowEnd: true,
        label: '射线',
      ),
    ]),
    DemoFrame('直线：没有端点，向两端无限延伸。', [
      const DemoShape.line(
        20,
        80,
        280,
        80,
        arrowStart: true,
        arrowEnd: true,
        label: '直线',
      ),
    ]),
  ],
  // 5-2 用圆规比较线段长短
  'math.g3.v1.u05.l02': [
    DemoFrame('有两条线段 AB 和 CD，没有尺子，怎样比谁长？', [
      const DemoShape.line(
        40,
        50,
        220,
        50,
        dotStart: true,
        dotEnd: true,
        label: 'AB',
      ),
      const DemoShape.line(
        40,
        120,
        160,
        120,
        dotStart: true,
        dotEnd: true,
        label: 'CD',
      ),
    ]),
    DemoFrame('把圆规的两脚分别对准 AB 的两个端点，圆规的张开度就是 AB 的长度。', [
      const DemoShape.line(
        40,
        50,
        220,
        50,
        dotStart: true,
        dotEnd: true,
        label: 'AB',
      ),
      const DemoShape.line(
        40,
        120,
        160,
        120,
        dotStart: true,
        dotEnd: true,
        label: 'CD',
      ),
      const DemoShape.box(34, 38, 192, 24, color: _hi),
    ]),
    DemoFrame('保持圆规不动，一只脚放在 C 点，另一只脚落在 CD 的延长线上。', [
      const DemoShape.line(
        40,
        50,
        220,
        50,
        dotStart: true,
        dotEnd: true,
        label: 'AB',
      ),
      const DemoShape.line(
        40,
        120,
        160,
        120,
        dotStart: true,
        dotEnd: true,
        label: 'CD',
      ),
      const DemoShape.line(40, 120, 220, 120, color: _hi, dotEnd: true),
    ]),
    DemoFrame('圆规脚落在 D 点的右边，说明 AB 比 CD 长。', [
      const DemoShape.line(
        40,
        50,
        220,
        50,
        dotStart: true,
        dotEnd: true,
        label: 'AB',
      ),
      const DemoShape.line(
        40,
        120,
        160,
        120,
        dotStart: true,
        dotEnd: true,
        label: 'CD',
      ),
      const DemoShape.line(160, 120, 220, 120, color: _hi, dotEnd: true),
      DemoShape.text(100, 138, 'AB 比 CD 长', size: 16, color: _hi),
    ]),
  ],
  // 5-5 整理和复习：线段、射线、直线和角
  'math.g3.v1.u05.l05': [
    for (var n = 0; n <= 4; n++)
      DemoFrame(
        const [
          '四种图形，先想想各叫什么名字。',
          '有 2 个端点的叫线段。',
          '有 1 个端点的叫射线。',
          '没有端点的叫直线。',
          '从一点引出两条射线组成角。',
        ][n],
        [
          const DemoShape.line(20, 40, 130, 40, dotStart: true, dotEnd: true),
          const DemoShape.line(
            160,
            40,
            280,
            40,
            dotStart: true,
            arrowEnd: true,
          ),
          const DemoShape.line(
            20,
            110,
            130,
            110,
            arrowStart: true,
            arrowEnd: true,
          ),
          const DemoShape.line(
            170,
            140,
            280,
            140,
            dotStart: true,
            arrowEnd: true,
          ),
          const DemoShape.line(
            170,
            140,
            240,
            85,
            dotStart: true,
            arrowEnd: true,
          ),
          DemoShape.text(
            20,
            8,
            n >= 1 ? '线段' : '?',
            color: n == 1 ? _hi : null,
            size: 16,
          ),
          DemoShape.text(
            160,
            8,
            n >= 2 ? '射线' : '?',
            color: n == 2 ? _hi : null,
            size: 16,
          ),
          DemoShape.text(
            20,
            122,
            n >= 3 ? '直线' : '?',
            color: n == 3 ? _hi : null,
            size: 16,
          ),
          DemoShape.text(
            170,
            148,
            n >= 4 ? '角' : '?',
            color: n == 4 ? _hi : null,
            size: 16,
          ),
        ],
      ),
  ],
  // 7-5 搭配：3 件上衣、2 条裤子，连线数一数
  'math.g3.v1.u07.l05': [
    for (var n = 0; n <= 3; n++)
      DemoFrame(
        const [
          '3 件上衣，2 条裤子，一套上衣配一条裤子。',
          '第 1 件上衣和 2 条裤子各连一条线，有 2 种穿法。',
          '第 2 件上衣也连 2 条，已有 4 种穿法。',
          '第 3 件上衣也连 2 条，一共 6 种穿法，也就是 3 × 2 = 6。',
        ][n],
        [
          for (var i = 0; i < 3; i++)
            DemoShape.rect(
              20,
              20 + i * 48.0,
              60,
              34,
              label: '上衣${i + 1}',
              color: const Color(0xFFFFE3A8),
            ),
          for (var j = 0; j < 2; j++)
            DemoShape.rect(
              220,
              36 + j * 72.0,
              60,
              34,
              label: '裤子${j + 1}',
              color: _blue,
            ),
          for (var i = 0; i < n; i++)
            for (var j = 0; j < 2; j++)
              DemoShape.line(80, 37 + i * 48.0, 220, 53 + j * 72.0, color: _hi),
        ],
      ),
  ],
  ...fractionAngleFrames,
};

List<DemoFrame>? demoFramesFor(String lessonId) => demoFramesByLesson[lessonId];
