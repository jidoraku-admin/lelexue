import 'package:flutter/widgets.dart';

/// 能给出画面视图的播放后端（S-78-c）。
/// 播放器（讲解片、故事片）遇到实现了它的后端时，把画面放在控制条上方；
/// 其他后端（纯假后端等）保持原样，不显示画面。
abstract interface class StoryFilmViewProvider {
  Widget buildView();
}
