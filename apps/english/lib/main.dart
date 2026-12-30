import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import 'data/analytics_startup.dart';
import 'data/caption_store.dart';
import 'data/english_editions.dart';
import 'data/progress_sync_scope.dart';
import 'ui/unit_list_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ensureEnglishVolume();
  loadEnglishCaptions();
  runApp(const LelexueEnglishApp());
}

class LelexueEnglishApp extends StatelessWidget {
  const LelexueEnglishApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '乐乐学 英语',
      debugShowCheckedModeBanner: false,
      theme: LxTheme.theme(),
      home: AnalyticsFlushScope(
        uploader: createAnalyticsUploader(),
        // 学生登录会话尚未接入应用壳；未登录时事件留在本地队列。
        userId: () => null,
        child: ProgressSyncScope(
          uploader: createProgressUploader(userId: () => null),
          userId: () => null,
          child: const UnitListPage(),
        ),
      ),
    );
  }
}
