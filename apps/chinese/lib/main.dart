// 乐乐学语文：独立运行入口（#4，CH-70）。
// 测试网站构建（scripts/web/build_web.sh）以此为 Web 入口；hub 内的入口见 entry.dart。
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/subject_code.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared/widgets/lx_ui.dart';

import 'data/caption_store.dart';
import 'entry.dart';

void main() {
  loadChineseCaptions();
  runApp(const LelexueChineseApp());
}

class LelexueChineseApp extends StatelessWidget {
  const LelexueChineseApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '乐乐学 语文',
      debugShowCheckedModeBanner: false,
      theme: LxTheme.theme(),
      home: buildSubjectEntry(
        userId: UserId('standalone-preview'),
        subject: SubjectCode.chinese,
        onExit: () {},
      ),
    );
  }
}
