import 'package:material_ui/material_ui.dart';

/// 关卡讲解前置页：先显示讲解动画，点「开始」后进入关卡本体。
/// 动画自带「跳过」；本页的按钮随时可进入关卡，不强制看完。
class IntroGate extends StatefulWidget {
  const IntroGate({
    super.key,
    required this.title,
    required this.intro,
    required this.next,
    this.startLabel = '开始',
  });

  final String title;
  final Widget intro;
  final Widget next;
  final String startLabel;

  @override
  State<IntroGate> createState() => _IntroGateState();
}

class _IntroGateState extends State<IntroGate> {
  bool _started = false;

  @override
  Widget build(BuildContext context) {
    if (_started) return widget.next;
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            widget.intro,
            const SizedBox(height: 16),
            ElevatedButton(
              key: const Key('intro-start'),
              onPressed: () => setState(() => _started = true),
              child: Text(widget.startLabel),
            ),
          ],
        ),
      ),
    );
  }
}
