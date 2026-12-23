// 学习屏只读眼睛成像演示（PH-IN-39 R0）：选眼型，看像落在视网膜前/上/后；点矫正看效果。不判星、不记进度。
import 'package:material_ui/material_ui.dart';

enum EyeKind { normal, myopia, hyperopia }

/// 像相对视网膜的位置（负=在前，0=在上，正=在后）。
double eyeImageOffset(EyeKind k, {required bool corrected}) {
  if (corrected) return 0.0;
  switch (k) {
    case EyeKind.normal:
      return 0.0;
    case EyeKind.myopia:
      return -0.25;
    case EyeKind.hyperopia:
      return 0.25;
  }
}

String eyeReadout(EyeKind k, {required bool corrected}) {
  if (k == EyeKind.normal) return '正常眼：像刚好落在视网膜上，看得清楚';
  if (corrected) {
    return k == EyeKind.myopia
        ? '戴凹透镜后光线先发散，像移到视网膜上，看清了'
        : '戴凸透镜后光线先会聚，像移到视网膜上，看清了';
  }
  return k == EyeKind.myopia
      ? '近视眼：像落在视网膜前，应戴凹透镜矫正'
      : '远视眼：像落在视网膜后，应戴凸透镜矫正';
}

class LearnEyeSim extends StatefulWidget {
  const LearnEyeSim({super.key, required this.hint});
  final String hint;

  @override
  State<LearnEyeSim> createState() => _LearnEyeSimState();
}

class _LearnEyeSimState extends State<LearnEyeSim> {
  EyeKind _kind = EyeKind.normal;
  bool _corrected = false;

  Widget _chip(EyeKind k, String name, String key) => ChoiceChip(
    key: Key(key),
    label: Text(name),
    selected: _kind == k,
    onSelected: (_) => setState(() {
      _kind = k;
      _corrected = false;
    }),
  );

  @override
  Widget build(BuildContext context) {
    final off = eyeImageOffset(_kind, corrected: _corrected);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(widget.hint),
        Wrap(
          spacing: 6,
          children: [
            _chip(EyeKind.normal, '正常眼', 'eye-normal'),
            _chip(EyeKind.myopia, '近视眼', 'eye-myopia'),
            _chip(EyeKind.hyperopia, '远视眼', 'eye-hyperopia'),
            FilterChip(
              key: const Key('eye-correct'),
              label: const Text('戴上矫正镜片'),
              selected: _corrected,
              onSelected: _kind == EyeKind.normal
                  ? null
                  : (v) => setState(() => _corrected = v),
            ),
          ],
        ),
        SizedBox(
          key: const Key('eye-canvas'),
          height: 120,
          width: double.infinity,
          child: CustomPaint(painter: _EyePainter(off)),
        ),
        Text(
          key: const Key('eye-readout'),
          eyeReadout(_kind, corrected: _corrected),
        ),
      ],
    );
  }
}

class _EyePainter extends CustomPainter {
  _EyePainter(this.offset);
  final double offset;

  @override
  void paint(Canvas canvas, Size size) {
    final mid = size.height / 2;
    final retinaX = size.width * 0.8;
    final eye = Paint()
      ..color = const Color(0xFF3B7DD8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawOval(
      Rect.fromLTRB(size.width * 0.35, 8, retinaX, size.height - 8),
      eye,
    );
    canvas.drawLine(
      Offset(retinaX, mid - 30),
      Offset(retinaX, mid + 30),
      Paint()
        ..color = const Color(0xFFC0392B)
        ..strokeWidth = 4,
    );
    final fx = retinaX + offset * size.width * 0.5;
    final ray = Paint()
      ..color = const Color(0xFFE6A100)
      ..strokeWidth = 2;
    for (final y in [-20.0, 20.0]) {
      canvas.drawLine(Offset(0, mid + y), Offset(size.width * 0.4, mid + y), ray);
      canvas.drawLine(Offset(size.width * 0.4, mid + y), Offset(fx, mid), ray);
    }
  }

  @override
  bool shouldRepaint(_EyePainter o) => o.offset != offset;
}
