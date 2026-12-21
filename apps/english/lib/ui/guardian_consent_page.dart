import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../domain/guardian_consent.dart';

/// 监护人同意页（WBS 17.9，英语-114，#911）。
/// 家长账号登录后确认，不做实名核验（0029 第 2 条）；提交时需再输一次家长口令。
/// 口令只在提交时传给 [onSubmit]，不缓存；同意方式待法务确认（0006 A2）。
class GuardianConsentPage extends StatefulWidget {
  const GuardianConsentPage({
    super.key,
    required this.studentId,
    required this.onSubmit,
    this.onDone,
  });

  final String studentId;
  final Future<ConsentOutcome> Function(String password, bool confirmed)
  onSubmit;
  final void Function(ConsentRecord record)? onDone;

  @override
  State<GuardianConsentPage> createState() => _GuardianConsentPageState();
}

String consentErrorText(ConsentError e) => switch (e) {
  ConsentError.notParent => '请先用家长账号登录',
  ConsentError.badRequest => '请勾选确认并输入口令',
  ConsentError.network => '网络不通，请稍后再试',
  ConsentError.rejected => '口令不正确或提交被拒绝，请重试',
};

class _GuardianConsentPageState extends State<GuardianConsentPage> {
  final _password = TextEditingController();
  bool _confirmed = false;
  bool _busy = false;
  String? _message;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_password.text.isEmpty) {
      setState(() => _message = consentErrorText(ConsentError.badRequest));
      return;
    }
    setState(() {
      _busy = true;
      _message = null;
    });
    final o = await widget.onSubmit(_password.text, _confirmed);
    if (!mounted) return;
    _password.clear();
    setState(() {
      _busy = false;
      _message = o.ok ? null : consentErrorText(o.error!);
    });
    if (o.ok) widget.onDone?.call(o.record!);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('监护人同意')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const Text('同意后，孩子才会开始记录学习数据。你可以随时撤回。'),
            LxCard(
              padding: EdgeInsets.zero,
              child: Material(
                type: MaterialType.transparency,
                child: CheckboxListTile(
                  key: const Key('consentCheck'),
                  value: _confirmed,
                  onChanged: _busy
                      ? null
                      : (v) => setState(() => _confirmed = v ?? false),
                  title: const Text('我是孩子的监护人，同意收集并使用其学习数据'),
                ),
              ),
            ),
            LxTextField(
              key: const Key('consentPassword'),
              controller: _password,
              obscureText: true,
              hint: '家长口令（再次确认）',
            ),
            const SizedBox(height: 16),
            if (_message != null)
              Text(_message!, key: const Key('consentError')),
            LxButton.primary(
              key: const Key('consentSubmit'),
              label: '确认同意',
              onPressed: _busy || !_confirmed ? null : _submit,
            ),
          ],
        ),
      ),
    );
  }
}
