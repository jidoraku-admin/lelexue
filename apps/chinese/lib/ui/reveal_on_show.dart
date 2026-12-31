// 讲解框出现时，若它在可滚动区域里，自动滚到完整可见（按钮不被屏幕下沿切掉）。
import 'package:material_ui/material_ui.dart';

class RevealOnShow extends StatefulWidget {
  const RevealOnShow({super.key, required this.child});
  final Widget child;

  @override
  State<RevealOnShow> createState() => _RevealOnShowState();
}

class _RevealOnShowState extends State<RevealOnShow> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Scrollable.maybeOf(context)?.position.ensureVisible(
        context.findRenderObject()!,
        alignment: 1,
        duration: const Duration(milliseconds: 200),
      );
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
