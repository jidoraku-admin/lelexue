// 乐乐学语文：独立运行入口（Web 构建与本地调试用，CH-70）。
// 正式入口由 hub 调用 entry.dart 的 buildSubjectEntry。
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/subject_code.dart';
import 'package:shared/core/user_id.dart';

import 'entry.dart';

void main() {
  runApp(const LelexueChineseApp());
}

class LelexueChineseApp extends StatelessWidget {
  const LelexueChineseApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '乐乐学 语文',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.red, useMaterial3: true),
      home: buildSubjectEntry(
        userId: UserId('dev-standalone'),
        subject: SubjectCode.chinese,
        onExit: () {},
      ),
    );
  }
}
