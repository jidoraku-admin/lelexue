import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

/// 视觉 v2 加载态：骨架占位代替 Material 默认转圈（EN-T-286）。
class LxLoadingView extends StatelessWidget {
  const LxLoadingView({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      key: const Key('lxLoadingView'),
      padding: const EdgeInsets.all(16),
      children: const [
        Padding(
          padding: EdgeInsets.only(bottom: 12),
          child: LxSkeleton(height: 96),
        ),
        Padding(
          padding: EdgeInsets.only(bottom: 12),
          child: LxSkeleton(height: 96),
        ),
      ],
    );
  }
}
