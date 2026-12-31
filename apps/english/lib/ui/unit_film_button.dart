import 'package:material_ui/material_ui.dart';
import 'package:shared/explain/explain_all.dart';
import 'package:shared/widgets/widgets.dart';

import 'explain_page.dart';

/// 单元片的「选看」按钮：片没有、没定稿或读不到时什么都不显示；点了进讲解播放器，不算必做、不影响进度。
class UnitFilmButton extends StatelessWidget {
  const UnitFilmButton({
    super.key,
    required this.film,
    required this.label,
    this.buttonKey,
  });

  final Future<ExplainLesson?> film;
  final String label;
  final Key? buttonKey;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<ExplainLesson?>(
      future: film,
      builder: (context, snap) {
        final lesson = snap.data;
        if (lesson == null) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Align(
            alignment: Alignment.centerLeft,
            child: LxButton.secondary(
              key: buttonKey,
              label: label,
              expand: false,
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<bool>(
                  builder: (_) => ExplainPage(lesson: lesson),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
