import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';

import 'sim.dart';

void main() => runApp(const PocApp());

class PocApp extends StatelessWidget {
  const PocApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 360,
            height: 120,
            child: GameWidget(game: ObservationGame()),
          ),
        ),
      ),
    );
  }
}
