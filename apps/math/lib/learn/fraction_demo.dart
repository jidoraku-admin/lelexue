// 学页「动一动」真操作：把一个长条平均分成 8 份，每点一次多涂 1 份（MA-72，教材第六单元分数的初步认识）。
// step 对应涂色份数 1..7，循环；画面下方说明分母（平均分成几份）与分子（取了几份）。
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show LxColors;

const fractionDemoParts = 8;

int fractionDemoShaded(int step) => step % (fractionDemoParts - 1) + 1;

String fractionDemoCaption(int step) {
  final n = fractionDemoShaded(step);
  return '平均分成 $fractionDemoParts 份，涂了 $n 份，就是 $n/$fractionDemoParts。'
      '下面的数 $fractionDemoParts 是分母，上面的数 $n 是分子。';
}

class FractionDemo extends StatelessWidget {
  const FractionDemo({super.key, required this.step});

  final int step;

  @override
  Widget build(BuildContext context) {
    final n = fractionDemoShaded(step);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          key: const Key('fraction-demo-bar'),
          children: [
            for (var i = 0; i < fractionDemoParts; i++)
              Expanded(
                child: Container(
                  key: Key('fraction-demo-part-$i'),
                  height: 40,
                  decoration: BoxDecoration(
                    color: i < n ? LxColors.sun : null,
                    border: Border.all(color: LxColors.text, width: 2),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          fractionDemoCaption(step),
          key: const Key('fraction-demo-caption'),
          style: const TextStyle(fontSize: 16),
        ),
      ],
    );
  }
}
