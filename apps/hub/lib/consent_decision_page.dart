import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

/// S-74-h：监护人同意决定页（同意 / 不同意两个明确选项，写明不同意的后果，链接隐私政策）。
/// 文书正文待律师定稿，现行文本标 [consentTextVersion]（v0）；换文书只换版本号与 [bodyText]。
/// 提交时把版本号一并交给 [onSubmit]，服务端记录在同意表的 text_version 列。
/// 口令只在提交时传出，不缓存。上线前仍须真人确认与法务复核（硬性规则 3）。
const consentTextVersion = 'v0';

/// 同意文书现行文本（v0，待律师）。
const consentBodyV0 =
    '同意后，孩子才会开始记录学习数据（答题结果、学习进度）。'
    '我们不收集真实姓名与精确位置，不展示广告。你可以随时撤回同意。';

/// 不同意的后果，必须明说。
const consentRefuseConsequence =
    '不同意：孩子仍可离线学习，但进度只保存在本机，'
    '不会上传，换设备后不能接着学，也没有成长记录和复习安排。';

enum ConsentChoice { grant, refuse }

class ConsentDecisionPage extends StatefulWidget {
  const ConsentDecisionPage({
    super.key,
    required this.onSubmit,
    required this.onOpenPrivacy,
    this.textVersion = consentTextVersion,
    this.bodyText = consentBodyV0,
  });

  /// 返回 null 表示成功，否则为要显示的错误文字。
  final Future<String?> Function(
    ConsentChoice choice,
    String password,
    String textVersion,
  )
  onSubmit;
  final VoidCallback onOpenPrivacy;
  final String textVersion;
  final String bodyText;

  @override
  State<ConsentDecisionPage> createState() => _ConsentDecisionPageState();
}

class _ConsentDecisionPageState extends State<ConsentDecisionPage> {
  final _password = TextEditingController();
  ConsentChoice? _choice;
  bool _busy = false;
  String? _message;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final choice = _choice;
    if (choice == null) return;
    if (_password.text.isEmpty) {
      setState(() => _message = '请输入家长口令');
      return;
    }
    setState(() {
      _busy = true;
      _message = null;
    });
    final err = await widget.onSubmit(
      choice,
      _password.text,
      widget.textVersion,
    );
    if (!mounted) return;
    _password.clear();
    setState(() {
      _busy = false;
      _message = err;
    });
  }

  Widget _option(Key key, ConsentChoice value, String title) => LxCard(
    padding: EdgeInsets.zero,
    child: Material(
      type: MaterialType.transparency,
      child: RadioListTile<ConsentChoice>(
        key: key,
        value: value,
        enabled: !_busy,
        title: Text(title),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('监护人同意')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.bodyText, key: const Key('consentBody')),
            const SizedBox(height: 4),
            Text(
              '文书版本：${widget.textVersion}',
              key: const Key('consentVersion'),
            ),
            TextButton(
              key: const Key('consentPrivacyLink'),
              onPressed: widget.onOpenPrivacy,
              child: const Text('查看《隐私政策》'),
            ),
            RadioGroup<ConsentChoice>(
              groupValue: _choice,
              onChanged: (v) => setState(() => _choice = v),
              child: Column(
                children: [
                  _option(
                    const Key('consentGrant'),
                    ConsentChoice.grant,
                    '我是孩子的监护人，同意收集并使用其学习数据',
                  ),
                  _option(
                    const Key('consentRefuse'),
                    ConsentChoice.refuse,
                    '不同意',
                  ),
                ],
              ),
            ),
            if (_choice == ConsentChoice.refuse)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  consentRefuseConsequence,
                  key: Key('consentRefuseConsequence'),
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
              label: _choice == ConsentChoice.refuse ? '确认不同意' : '确认同意',
              onPressed: _busy || _choice == null ? null : _submit,
            ),
          ],
        ),
      ),
    );
  }
}
