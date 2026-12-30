/// 运营审核页（S-72-c，决定 0092、docs/architecture/shared/feedback.md 第 3 节）。
/// 只有运营会话可见；学生与家长界面不引用本文件。列表不含账号。
library;

import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

/// 一条纠错或评价（审核接口返回，不含 account_id）。
class FeedbackItem {
  const FeedbackItem({
    required this.id,
    required this.subject,
    required this.position,
    required this.category,
    required this.submitterRole,
    required this.kind,
    required this.wrongKind,
    required this.expected,
    required this.reasons,
    required this.textbookPage,
    required this.evidenceComplete,
    required this.text,
    required this.status,
  });

  final int id;
  final String subject;
  final String position;
  final String category;
  final String submitterRole;
  final String kind;
  final String? wrongKind;
  final String? expected;
  final List<String> reasons;
  final String? textbookPage;
  final bool evidenceComplete;
  final String? text;
  final String status;

  /// 身份服务返回小驼峰（targetId、submitterRole…），导出脚本和旧测试用下划线：两种都认。
  factory FeedbackItem.fromJson(Map<String, dynamic> j) {
    Object? v(String camel) =>
        j[camel] ??
        j[camel.replaceAllMapped(
            RegExp(r'[A-Z]'), (m) => '_${m[0]!.toLowerCase()}')];
    final unit = v('unit'), lesson = v('lesson'), target = v('targetId');
    final sec = v('positionSec');
    final pos = [
      if (unit != null) '$unit',
      if (lesson != null) '$lesson',
      if (target != null) '$target',
      if (sec != null) '$sec 秒',
    ].join(' / ');
    final unsure = v('expectedUnsure') == true;
    return FeedbackItem(
      id: (j['id'] as num).toInt(),
      subject: v('subject') as String? ?? '',
      position: pos,
      category: v('category') as String? ?? 'other',
      submitterRole: v('submitterRole') as String? ?? '',
      kind: v('kind') as String? ?? 'correction',
      wrongKind: v('wrongKind') as String?,
      expected: unsure ? '提交人不确定正确答案' : v('expected') as String?,
      reasons: [for (final r in (v('reasons') as List? ?? const [])) '$r'],
      textbookPage: v('textbookPage')?.toString(),
      evidenceComplete: v('evidenceComplete') == true,
      text: v('text') as String?,
      status: v('status') as String? ?? 'new',
    );
  }
}

class FeedbackFilter {
  const FeedbackFilter({this.subject, this.category, this.status, this.role});
  final String? subject, category, status, role;
}

/// 审核排序：老师内容错误 > 依据齐全 > 其他；同级按 id 倒序（新的在前）。
List<FeedbackItem> sortFeedback(Iterable<FeedbackItem> items) {
  int rank(FeedbackItem i) {
    if (i.submitterRole == 'teacher' && i.category == 'content_error') return 0;
    return i.evidenceComplete ? 1 : 2;
  }

  final list = items.toList();
  list.sort((a, b) {
    final r = rank(a).compareTo(rank(b));
    return r != 0 ? r : b.id.compareTo(a.id);
  });
  return list;
}

abstract class FeedbackAdminClient {
  Future<List<FeedbackItem>> list(FeedbackFilter filter);

  /// decision：adopted / rejected / duplicate；adopted 须带 note 与 owner。
  Future<void> decide(int id, String decision, {String? note, String? owner});

  Future<void> markDone(int id);
}

class HttpFeedbackAdminClient implements FeedbackAdminClient {
  HttpFeedbackAdminClient({
    required this.baseUrl,
    required this.operatorToken,
    this.serviceKey,
    http.Client? client,
  }) : _client = client ?? http.Client();

  final String baseUrl;
  final String operatorToken;
  final String? serviceKey;
  final http.Client _client;

  Map<String, String> get _headers => <String, String>{
        'Content-Type': 'application/json',
        'X-Lelexue-Operator-Token': operatorToken,
        'X-Lelexue-Service-Key': ?serviceKey,
      };

  @override
  Future<List<FeedbackItem>> list(FeedbackFilter f) async {
    final q = <String, String>{
      if (f.status != null) 'status': f.status!,
      if (f.subject != null) 'subject': f.subject!,
      if (f.category != null) 'category': f.category!,
      if (f.role != null) 'submitter_role': f.role!,
    };
    final res = await _client.get(
        Uri.parse('$baseUrl/admin/feedback')
            .replace(queryParameters: q.isEmpty ? null : q),
        headers: _headers);
    if (res.statusCode != 200) throw StateError('http ${res.statusCode}');
    final body = jsonDecode(utf8.decode(res.bodyBytes));
    final raw =
        body is Map ? (body['items'] as List? ?? const []) : body as List;
    return [
      for (final e in raw) FeedbackItem.fromJson(e as Map<String, dynamic>)
    ];
  }

  @override
  Future<void> decide(int id, String decision,
      {String? note, String? owner}) async {
    final res = await _client.put(
        Uri.parse('$baseUrl/admin/feedback/$id/decision'),
        headers: _headers,
        body: jsonEncode(
            <String, dynamic>{'decision': decision, 'note': note, 'owner': owner}));
    if (res.statusCode != 200) throw StateError('http ${res.statusCode}');
  }

  @override
  Future<void> markDone(int id) async {
    final res = await _client.put(
        Uri.parse('$baseUrl/admin/feedback/$id/done'),
        headers: _headers);
    if (res.statusCode != 200) throw StateError('http ${res.statusCode}');
  }
}

const _subjects = <String, String>{
  'english': '英语',
  'math': '数学',
  'chinese': '语文',
  'physics': '物理',
  'chemistry': '化学',
  'shared': '共通',
};
const _categories = <String, String>{
  'content_error': '内容错误',
  'picture_sound': '画面或声音问题',
  'too_hard_easy': '太难或太简单',
  'not_fun': '不好玩',
  'bug': '卡住或打不开',
  'other': '其他',
};
const _statuses = <String, String>{
  'new': '新提交',
  'adopted': '已采用',
  'rejected': '不采用',
  'duplicate': '重复',
  'done': '已处理',
};
const _roles = <String, String>{
  'teacher': '老师',
  'student': '学生',
  'parent': '家长',
};
const _wrongKinds = <String, String>{
  'wrong_answer': '答案错',
  'wrong_char_or_pinyin': '字或拼音错',
  'wrong_picture_sound': '画面或声音错',
  'unclear': '看不清楚',
  'other': '其他',
};

/// 入口门：只有拿到运营令牌才构建审核页，否则什么也不显示。
class FeedbackAdminGate extends StatelessWidget {
  const FeedbackAdminGate({
    super.key,
    required this.operatorToken,
    required this.clientFor,
  });

  final String? operatorToken;
  final FeedbackAdminClient Function(String token) clientFor;

  @override
  Widget build(BuildContext context) {
    final t = operatorToken;
    if (t == null || t.isEmpty) return const SizedBox.shrink();
    return FeedbackAdminPage(client: clientFor(t));
  }
}

class FeedbackAdminPage extends StatefulWidget {
  const FeedbackAdminPage({super.key, required this.client});
  final FeedbackAdminClient client;

  @override
  State<FeedbackAdminPage> createState() => _FeedbackAdminPageState();
}

class _FeedbackAdminPageState extends State<FeedbackAdminPage> {
  String? _subject, _category, _status, _role;
  List<FeedbackItem> _items = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await widget.client.list(FeedbackFilter(
          subject: _subject,
          category: _category,
          status: _status,
          role: _role));
      if (!mounted) return;
      setState(() {
        _items = sortFeedback(items);
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = '加载失败，请重试';
        _loading = false;
      });
    }
  }

  Future<void> _act(Future<void> Function() f) async {
    try {
      await f();
    } catch (_) {
      if (mounted) setState(() => _error = '操作失败，请重试');
      return;
    }
    await _load();
  }

  Future<void> _adopt(FeedbackItem item) async {
    final note = TextEditingController();
    String? owner;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: const Text('采用'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(
              key: const Key('adopt-note'),
              controller: note,
              decoration: const InputDecoration(labelText: '怎么改'),
              onChanged: (_) => setD(() {}),
            ),
            DropdownButton<String>(
              key: const Key('adopt-owner'),
              hint: const Text('归属'),
              value: owner,
              items: [
                for (final e in _subjects.entries)
                  DropdownMenuItem(value: e.key, child: Text(e.value)),
              ],
              onChanged: (v) => setD(() => owner = v),
            ),
          ]),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('取消')),
            TextButton(
              key: const Key('adopt-confirm'),
              onPressed: note.text.trim().isEmpty || owner == null
                  ? null
                  : () => Navigator.pop(ctx, true),
              child: const Text('确定'),
            ),
          ],
        ),
      ),
    );
    if (ok == true) {
      await _act(() => widget.client
          .decide(item.id, 'adopted', note: note.text.trim(), owner: owner));
    }
  }

  Widget _filterBox(String label, Map<String, String> options, String? value,
      void Function(String?) set, Key key) {
    return DropdownButton<String?>(
      key: key,
      hint: Text(label),
      value: value,
      items: [
        DropdownMenuItem<String?>(value: null, child: Text('全部$label')),
        for (final e in options.entries)
          DropdownMenuItem<String?>(value: e.key, child: Text(e.value)),
      ],
      onChanged: (v) {
        set(v);
        _load();
      },
    );
  }

  Widget _card(FeedbackItem i) {
    final unsure = i.expected == 'unsure';
    final lines = <String>[
      '${_subjects[i.subject] ?? i.subject} · ${i.position}',
      '类别：${_categories[i.category] ?? i.category} · '
          '提交人：${_roles[i.submitterRole] ?? i.submitterRole} · '
          '状态：${_statuses[i.status] ?? i.status}',
      if (i.kind == 'correction') ...[
        '错在哪：${_wrongKinds[i.wrongKind] ?? i.wrongKind ?? '未填'}',
        unsure ? '提交人不确定正确答案' : '应该是：${i.expected ?? '未填'}',
      ] else
        '评价理由：${i.reasons.isEmpty ? '未填' : i.reasons.join('、')}',
      if (i.textbookPage != null) '教材页码：${i.textbookPage}',
      i.evidenceComplete ? '依据：齐全' : '依据：缺',
      if (i.text != null && i.text!.isNotEmpty) '原文：${i.text}',
    ];
    return Card(
      key: Key('fb-${i.id}'),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (final l in lines) Text(l),
          Wrap(spacing: 8, children: [
            if (i.status == 'new') ...[
              ElevatedButton(
                  key: Key('adopt-${i.id}'),
                  onPressed: () => _adopt(i),
                  child: const Text('采用')),
              OutlinedButton(
                  key: Key('reject-${i.id}'),
                  onPressed: () =>
                      _act(() => widget.client.decide(i.id, 'rejected')),
                  child: const Text('不采用')),
              OutlinedButton(
                  key: Key('dup-${i.id}'),
                  onPressed: () =>
                      _act(() => widget.client.decide(i.id, 'duplicate')),
                  child: const Text('重复')),
            ],
            if (i.status == 'adopted')
              OutlinedButton(
                  key: Key('done-${i.id}'),
                  onPressed: () => _act(() => widget.client.markDone(i.id)),
                  child: const Text('标为已处理')),
          ]),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('纠错与评价审核')),
      body: Column(children: [
        Wrap(spacing: 8, children: [
          _filterBox('科目', _subjects, _subject, (v) => _subject = v,
              const Key('f-subject')),
          _filterBox('类别', _categories, _category, (v) => _category = v,
              const Key('f-category')),
          _filterBox('状态', _statuses, _status, (v) => _status = v,
              const Key('f-status')),
          _filterBox(
              '身份', _roles, _role, (v) => _role = v, const Key('f-role')),
        ]),
        if (_error != null) Text(_error!, key: const Key('fb-error')),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : ListView(children: [for (final i in _items) _card(i)]),
        ),
      ]),
    );
  }
}

/// 运营入口页：地址 `#/admin/feedback`，不在任何学生或家长界面里放链接。
/// 运营令牌由运营自己输入，只放在本页内存里，不保存、不写日志。
class FeedbackAdminEntryPage extends StatefulWidget {
  const FeedbackAdminEntryPage({super.key, required this.baseUrl, this.client});

  /// 身份服务地址，如 `/api/identity`；审核接口在其下 `/admin/feedback`。
  final String baseUrl;

  /// 测试注入。
  final http.Client? client;

  @override
  State<FeedbackAdminEntryPage> createState() => _FeedbackAdminEntryPageState();
}

class _FeedbackAdminEntryPageState extends State<FeedbackAdminEntryPage> {
  final _token = TextEditingController();
  String? _active;

  @override
  void dispose() {
    _token.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = _active;
    if (t != null) {
      return FeedbackAdminGate(
        operatorToken: t,
        clientFor: (tok) => HttpFeedbackAdminClient(
            baseUrl: widget.baseUrl, operatorToken: tok, client: widget.client),
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('反馈审核（运营）')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('请输入运营令牌。令牌只留在本页，关闭页面即清除。'),
          const SizedBox(height: 12),
          TextField(
            key: const Key('adminTokenField'),
            controller: _token,
            obscureText: true,
            decoration: const InputDecoration(labelText: '运营令牌'),
          ),
          const SizedBox(height: 12),
          FilledButton(
            key: const Key('adminTokenGo'),
            onPressed: () {
              final v = _token.text.trim();
              if (v.isNotEmpty) setState(() => _active = v);
            },
            child: const Text('进入'),
          ),
        ]),
      ),
    );
  }
}
