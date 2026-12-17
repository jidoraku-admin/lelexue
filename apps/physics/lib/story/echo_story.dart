// 第二章动画故事「回声山谷」（PH-206，Refs #5）：分镜与台词已移入
// assets/data/story/echo.json（PH-IN-24 · E2），本文件只留资源路径与读取入口。
// 视觉健康（0043）：数据不含闪烁；播放经 StoryChain/ConceptPlayer（可跳过、可重看）。
import 'race_story.dart';
import 'story_data.dart';

/// 回声山谷故事数据文件；4 段，分别前置于 PH-201 至 PH-204。
const echoStoryAsset = 'assets/data/story/echo.json';

Future<List<StorySegment>> loadEchoStory() => loadStorySegments(echoStoryAsset);
