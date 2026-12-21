import 'package:material_ui/material_ui.dart';
import 'package:shared/story_film/story_film_all.dart';

import 'story_intro_page.dart';

/// 单元故事片播放页（EN-T-298）：不自动播放、可跳过；看完或跳过回到单元页进第一课；
/// 片子打开失败时退回原开场故事（[StoryIntroPage]）。
class StoryFilmPage extends StatefulWidget {
  const StoryFilmPage({
    super.key,
    required this.film,
    required this.unitAssetPath,
    this.backendFactory,
  });

  final StoryFilm film;
  final String unitAssetPath;

  /// 测试可注入假后端；缺省走 video_player。
  final StoryFilmBackendFactory? backendFactory;

  @override
  State<StoryFilmPage> createState() => _StoryFilmPageState();
}

class _StoryFilmPageState extends State<StoryFilmPage> {
  late final VideoPlayerStoryFilmBackend _video = VideoPlayerStoryFilmBackend();

  void _leave() {
    if (mounted) Navigator.of(context).pop();
  }

  /// 地址无法解析时播放组件会在 initState 中同步回调，推迟到本帧之后再换页。
  void _fallback() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => StoryIntroPage(assetPath: widget.unitAssetPath),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final custom = widget.backendFactory;
    return Scaffold(
      appBar: AppBar(title: Text(widget.film.title)),
      body: ListView(
        children: [
          if (custom == null) _video.buildView(),
          StoryFilmPlayer(
            film: widget.film,
            backendFactory: custom ?? () => _video,
            onFinishedGoLesson: _leave,
            onSkip: _leave,
            onFallback: _fallback,
          ),
        ],
      ),
    );
  }
}
