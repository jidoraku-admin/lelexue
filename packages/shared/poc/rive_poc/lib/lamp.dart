import 'package:flutter/widgets.dart';
import 'package:rive/rive.dart';

/// 灯灯四态（0023 第 2 条）：待机、提示、鼓励、答错。
enum LampState { idle, hint, cheer, wrong }

/// 状态到 Rive 状态机输入名的约定（素材侧须提供同名输入，见 README）。
const lampInputNames = <LampState, String>{
  LampState.idle: 'idle',
  LampState.hint: 'hint',
  LampState.cheer: 'cheer',
  LampState.wrong: 'wrong',
};

/// 灯灯状态机：纯 Dart 状态，驱动 Rive 输入；待机为回落态。
class LampMachine extends ChangeNotifier {
  LampState _state = LampState.idle;
  LampState get state => _state;

  void trigger(LampState next) {
    if (next == _state) return;
    _state = next;
    notifyListeners();
  }

  /// 一次性状态（提示、鼓励、答错）结束后回落待机。
  void settle() => trigger(LampState.idle);
}

/// 用 Rive 加载灯灯素材；素材不存在或加载失败时回退为占位（0023 第 4 条，widget 回退）。
class LampRive extends StatelessWidget {
  const LampRive({super.key, required this.loader, this.fallback});

  final FileLoader loader;
  final Widget? fallback;

  @override
  Widget build(BuildContext context) {
    return RiveWidgetBuilder(
      fileLoader: loader,
      builder: (context, state) => switch (state) {
        RiveLoaded() => RiveWidget(controller: state.controller),
        RiveFailed() => fallback ?? const SizedBox.shrink(),
        _ => const SizedBox.shrink(),
      },
    );
  }
}
