import 'package:material_ui/material_ui.dart';
import 'package:rive/rive.dart';

import 'lamp.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await RiveNative.init();
  runApp(const PocApp());
}

class PocApp extends StatefulWidget {
  const PocApp({super.key});

  @override
  State<PocApp> createState() => _PocAppState();
}

class _PocAppState extends State<PocApp> {
  final machine = LampMachine();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: Column(
          children: [
            Expanded(
              child: LampRive(
                loader: FileLoader.fromAsset('assets/lamp.riv',
                    riveFactory: Factory.rive),
                fallback: const Center(child: Text('灯灯素材未提供（PoC 回退）')),
              ),
            ),
            Wrap(children: [
              for (final s in LampState.values)
                TextButton(
                    onPressed: () => machine.trigger(s), child: Text(s.name)),
            ]),
          ],
        ),
      ),
    );
  }
}
