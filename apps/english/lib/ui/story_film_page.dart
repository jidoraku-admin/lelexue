import 'package:material_ui/material_ui.dart';
import 'package:shared/story_film/story_film_all.dart';

import '../feedback_entry.dart';
import '../data/story_repository.dart';
import 'story_intro_page.dart';
import 'story_player_page.dart';

/// 单元「看故事」播放页（EN-T-298）：点卡片才进来，进来也不自动播放（0043）。
/// 看完点「去学第一课」或点「跳过」都返回 true，由单元页接着进第一课；
/// 打不开或播放出错时退回原开场故事（[StoryIntroPage]）。
class StoryFilmPage extends StatefulWidget {
  const StoryFilmPage({
    super.key,
    required this.film,
    required this.assetPath,
    this.backendFactory = _defaultBackend,
  });

  final StoryFilm film;
  final String assetPath;
  final StoryFilmBackendFactory backendFactory;

  static StoryFilmBackend _defaultBackend() => VideoPlayerStoryFilmBackend();

  @override
  State<StoryFilmPage> createState() => _StoryFilmPageState();
}

class _StoryFilmPageState extends State<StoryFilmPage> {
  StoryFilmBackend? _backend;

  StoryFilmBackend _create() {
    final b = widget.backendFactory();
    _backend = b;
    // 打开后后端状态变化时刷新，让画面出现。
    b.addListener(() {
      if (mounted) setState(() {});
    });
    return b;
  }

  @override
  Widget build(BuildContext context) {
    final b = _backend;
    return Scaffold(
      appBar: AppBar(title: Text(widget.film.title)),
      body: SafeArea(
        child: ListView(
          children: [
            if (b is VideoPlayerStoryFilmBackend) b.buildView(),
            StoryFilmPlayer(
              film: widget.film,
              feedback: englishFilmFeedback(filmId: widget.film.id),
              backendFactory: _create,
              onFinishedGoLesson: () => Navigator.of(context).pop(true),
              onSkip: () => Navigator.of(context).pop(true),
              // 没配影片地址时共通播放器在 initState 里就回调；此时直接换页会在构建期间改导航，
              // 报红屏或留白（EN-T-554），所以等这一帧画完再换。
              onFallback: () =>
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (!mounted) return;
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute(
                        builder: (_) {
                          // PEP 单元的单元数据没有角色台词，原开场故事是空白页（EN-T-515）：
                          // 退回本单元的故事分镜；没有故事数据才用原开场故事。
                          final story = widget.assetPath.contains('/pep/')
                              ? StoryRepository.storyPathFor(widget.assetPath)
                              : null;
                          return story != null
                              ? StoryPlayerPage(title: '动画开场', storyPath: story)
                              : StoryIntroPage(assetPath: widget.assetPath);
                        },
                      ),
                    );
                  }),
            ),
          ],
        ),
      ),
    );
  }
}
