/// Flame 适配器（S-12-g）。
///
/// 依据 决定 0023 第 1、4、5 条：Flame 只在 packages/shared 内引入，
/// 学科经 [AnimationService] 与资源键调用，不直接依赖 flame。
/// 本后端只支持 [AnimationKind.simulation]；场景（FlameGame）由共通按键登记，
/// 键未登记或场景创建失败时抛异常，封装自动回退到 widget（0023 第 4 条）。
library flame_backend;

import 'package:flame/game.dart';

import 'animation.dart';
import 'animation_impl.dart';

/// 场景工厂：每次创建一个新的 [FlameGame]。
typedef FlameSceneFactory = FlameGame Function();

class FlameAnimationBackend extends AnimationBackend {
  FlameAnimationBackend({Map<AnimationKey, FlameSceneFactory>? scenes})
      : _scenes = Map.of(scenes ?? const {});

  final Map<AnimationKey, FlameSceneFactory> _scenes;

  /// 登记一个模拟场景。
  void registerScene(AnimationKey key, FlameSceneFactory factory) {
    _scenes[key] = factory;
  }

  @override
  AnimationEngine get engine => AnimationEngine.flame;

  @override
  bool supports(AnimationKey key, AnimationKind kind) =>
      kind == AnimationKind.simulation && _scenes.containsKey(key);

  @override
  FlameAnimationDriver createDriver(AnimationKey key, AnimationKind kind) {
    final factory = _scenes[key];
    if (kind != AnimationKind.simulation || factory == null) {
      throw ArgumentError.value(key.value, 'key', 'no flame scene');
    }
    return FlameAnimationDriver(factory());
  }
}

/// 承载一个 [FlameGame]。界面层经共通的展示组件读取 [game] 渲染，学科不接触它。
class FlameAnimationDriver extends AnimationDriver {
  FlameAnimationDriver(this.game);

  final FlameGame game;

  @override
  void start() => game.resumeEngine();

  @override
  void pause() => game.pauseEngine();

  @override
  void resume() => game.resumeEngine();

  /// 模拟类动画没有状态机。
  @override
  void setState(String state) {
    throw UnsupportedError('flame simulation has no state machine');
  }

  @override
  void dispose() {
    game.pauseEngine();
    game.onRemove();
  }
}
