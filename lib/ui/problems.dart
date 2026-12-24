import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:file_selector/file_selector.dart';
import 'package:material_ui/material_ui.dart';

import '../core/app.dart';
import '../core/bank.dart';
import '../core/judge.dart';
import '../core/store.dart';
import '../core/time.dart';
import 'widgets.dart';

class ProblemList extends StatefulWidget {
  const ProblemList({super.key});
  @override
  State<ProblemList> createState() => _ProblemListState();
}

class _ProblemListState extends State<ProblemList> {
  String q = '', tag = '';
  int diff = 0, st = 0;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context), all = app.bank.all;
    final tags = all.map((p) => p.tag).toSet().toList()..sort();
    final l = all.where((p) {
      if (q.isNotEmpty && !p.label.toLowerCase().contains(q.toLowerCase())) return false;
      if (tag.isNotEmpty && p.tag != tag) return false;
      if (diff > 0 && p.diff != diff) return false;
      final s = app.progress(p.id), done = app.problemDone(p.id);
      return switch (st) {
        1 => !done && s['tries'] == null,
        2 => !done && s['tries'] != null,
        3 => app.passed(p.id),
        4 => app.passed(p.id) && !app.understood(p.id),
        5 => p.needsReview,
        _ => true,
      };
    }).toList();
    final header = Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(width: 220, child: TextField(decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Tìm tên hoặc số bài'), onChanged: (v) => setState(() => q = v.trim()))),
              SizedBox(width: 230, child: DropdownButton<int>(isExpanded: true, value: st, onChanged: (v) => setState(() => st = v!), items: const [
                DropdownMenuItem(value: 0, child: Text('Mọi trạng thái')),
                DropdownMenuItem(value: 1, child: Text('Chưa làm')),
                DropdownMenuItem(value: 2, child: Text('Đang làm')),
                DropdownMenuItem(value: 3, child: Text('Mã chạy đúng')),
                DropdownMenuItem(value: 4, child: Text('Đúng nhưng chưa trả lời câu hỏi')),
                DropdownMenuItem(value: 5, child: Text('Cần xem lại đề')),
              ])),
              SizedBox(width: 150, child: DropdownButton<int>(isExpanded: true, value: diff, onChanged: (v) => setState(() => diff = v!), items: [
                const DropdownMenuItem(value: 0, child: Text('Mọi độ khó')),
                for (final d in diffName.entries) DropdownMenuItem(value: d.key, child: Text(d.value)),
              ])),
              SizedBox(width: 190, child: DropdownButton<String>(isExpanded: true, value: tags.contains(tag) ? tag : '', onChanged: (v) => setState(() => tag = v!), items: [
                const DropdownMenuItem(value: '', child: Text('Mọi chủ đề')),
                for (final x in tags) DropdownMenuItem(value: x, child: Text(x)),
              ])),
              Text('${l.length} bài'),
              TextButton.icon(onPressed: () => editProblem(context, null), icon: const Icon(Icons.add), label: const Text('Thêm bài')),
            ],
          ),
        ),
        if (!app.bank.hasPack) const Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: Note('Chưa nhập gói đề nên chưa xem được nội dung bài. Vào Cài đặt → Gói đề từ sách để chọn tệp GoiDe_200bai.zip.', tone: Tone.warn)),
      ],
    );
    return ListView.builder(
            itemCount: l.length + 1,
            itemBuilder: (c, i) {
              if (i == 0) return header;
              final p = l[i - 1], s = app.progress(p.id);
              return ListTile(
                leading: CircleAvatar(
                  backgroundColor: app.passed(p.id) ? Theme.of(c).colorScheme.primary : null,
                  foregroundColor: app.passed(p.id) ? Theme.of(c).colorScheme.onPrimary : null,
                  child: p.custom ? const Icon(Icons.edit_note) : Text(p.id),
                ),
                title: Text(p.title),
                subtitle: Text('${diffName[p.diff]} • ${p.tag} • ${dur(p.minutes)}${p.page > 0 ? ' • trang PDF ${p.page}' : ''}'),
                trailing: StatusChips(p.id, compact: true, last: s['last'] as String?),
                onTap: () => Navigator.push(c, MaterialPageRoute<void>(builder: (_) => ProblemPage(p.id))),
              );
            },
    );
  }
}

/// Hai trạng thái tách biệt: "Mã chạy đúng" và "Đã hiểu bài".
class StatusChips extends StatelessWidget {
  const StatusChips(this.id, {super.key, this.compact = false, this.last});
  final String id;
  final bool compact;
  final String? last;
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context), ac = app.passed(id), qz = app.understood(id), self = app.progress(id)['self'] == true;
    final k = Theme.of(context).colorScheme;
    if (compact) {
      return Row(mainAxisSize: MainAxisSize.min, children: [
        if (self && !ac) Tooltip(message: 'Tự đánh dấu, chưa chấm', child: Icon(Icons.person, color: k.tertiary, size: 20)),
        Tooltip(message: ac ? 'Mã chạy đúng' : (last == null ? 'Chưa chấm' : 'Chưa đạt'), child: Icon(ac ? Icons.check_circle : (last == null ? Icons.radio_button_unchecked : Icons.timelapse), color: ac ? k.primary : k.outline)),
        const SizedBox(width: 6),
        Tooltip(message: qz ? 'Đã hoàn thành câu hỏi hiểu bài' : 'Chưa trả lời câu hỏi hiểu bài', child: Icon(qz ? Icons.psychology : Icons.psychology_outlined, color: qz ? k.primary : k.outline)),
      ]);
    }
    Widget chip(bool on, String a, String b, IconData ic) => Chip(avatar: Icon(ic, size: 18, color: on ? k.primary : k.outline), label: Text(on ? a : b));
    return Wrap(spacing: 8, runSpacing: 8, children: [
      chip(ac, 'Mã chạy đúng (${app.progress(id)['acTests'] ?? '?'} ca)', 'Mã chưa được xác nhận đúng', Icons.check_circle),
      chip(qz, 'Đã hoàn thành câu hỏi hiểu bài', 'Chưa trả lời câu hỏi hiểu bài', Icons.psychology),
      if (self && !ac) const Chip(avatar: Icon(Icons.person, size: 18), label: Text('Bạn tự đánh dấu, chưa chấm')),
    ]);
  }
}

class ProblemPage extends StatefulWidget {
  const ProblemPage(this.id, {super.key});
  final String id;
  @override
  State<ProblemPage> createState() => _ProblemPageState();
}

const _template = '#include <bits/stdc++.h>\nusing namespace std;\n\nint main() {\n    ios::sync_with_stdio(false);\n    cin.tie(nullptr);\n\n    return 0;\n}\n';

class _ProblemPageState extends State<ProblemPage> {
  final src = TextEditingController(), note = TextEditingController();
  JudgeResult? res;
  bool busy = false, hint = false, asText = false;
  (int, int)? prog;
  App? app;
  Future<List<TestCase>>? tests;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (app != null) return;
    final a = app = AppScope.read(context);
    src.text = a.store.get('source', widget.id)?['s'] as String? ?? _template;
    note.text = a.store.get('note', widget.id)?['s'] as String? ?? '';
    tests = a.bank.tests(a.bank.find(widget.id)!);
  }

  void _save() {
    final a = app!;
    if (src.text != (a.store.get('source', widget.id)?['s'] ?? _template)) a.store.put('source', widget.id, {'s': src.text});
    if (note.text != (a.store.get('note', widget.id)?['s'] ?? '')) a.store.put('note', widget.id, {'s': note.text});
  }

  @override
  void dispose() {
    final a = app, s = src.text, n = note.text, id = widget.id;
    if (a != null) {
      // Ghi sau khi khung hình kết thúc để không báo thay đổi giữa lúc dựng cây.
      Future.microtask(() {
        if (s != (a.store.get('source', id)?['s'] ?? _template)) a.store.put('source', id, {'s': s});
        if (n != (a.store.get('note', id)?['s'] ?? '')) a.store.put('note', id, {'s': n});
      });
    }
    src.dispose();
    note.dispose();
    super.dispose();
  }

  Future<void> _judge(Problem p) async {
    final a = app!;
    _save();
    if (!a.canJudgeHere) {
      if (!a.sync.connected) {
        setState(() => res = JudgeResult(Verdict.unavailable, message: 'Điện thoại không tự chạy mã C++ được một cách an toàn. Hãy kết nối với máy tính (Cài đặt → Ghép nối) rồi chấm lại. Mã của bạn đã được lưu trên máy này.'));
        return;
      }
      if (a.local['judgeConsent'] != true) {
        final ok = await confirm(
          context,
          'Gửi mã sang máy tính để chấm?',
          'Mã C++ của bài này sẽ được mã hóa và gửi trực tiếp qua mạng nội bộ tới "${a.sync.peerName}", biên dịch và chạy trong hộp cát ở đó. Không có máy chủ bên ngoài nào tham gia.\n\nĐồng ý sẽ áp dụng cho các lần chấm sau; bạn có thể rút lại trong Cài đặt → Ghép nối.',
          yes: 'Đồng ý và chấm',
        );
        if (!ok || !mounted) return;
        a.setLocal({'judgeConsent': true});
      }
    }
    setState(() {
      busy = true;
      res = null;
      prog = null;
    });
    JudgeResult r;
    try {
      r = await a.judgeProblem(p, src.text, progress: (x, y) {
        if (mounted) setState(() => prog = (x, y));
      });
    } catch (e) {
      r = JudgeResult(Verdict.unavailable, message: 'Lỗi khi chấm: $e');
    }
    if (!mounted) return;
    setState(() {
      busy = false;
      res = r;
    });
  }

  Future<void> _load() async {
    final f = await openFile(acceptedTypeGroups: [if (!Platform.isAndroid) const XTypeGroup(label: 'C++', extensions: ['cpp', 'cc', 'cxx', 'txt'])]);
    if (f == null) return;
    final b = await f.readAsBytes();
    if (b.length > 1 << 20) {
      if (mounted) toast(context, 'Tệp quá lớn, không giống mã nguồn.');
      return;
    }
    setState(() => src.text = utf8.decode(b, allowMalformed: true));
    _save();
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context), p = a.bank.find(widget.id);
    if (p == null) return Scaffold(appBar: AppBar(), body: const Center(child: Text('Bài này không còn.')));
    final wide = MediaQuery.sizeOf(context).width >= 1100;
    final left = _statement(a, p), right = _work(a, p);
    return Scaffold(
      appBar: AppBar(
        title: Text(p.label),
        actions: [
          IconButton(tooltip: 'Sửa đề, thời lượng, ca kiểm thử', icon: const Icon(Icons.edit), onPressed: () async {
            await editProblem(context, p);
            if (mounted) setState(() => tests = a.bank.find(widget.id) == null ? tests : a.bank.tests(a.bank.find(widget.id)!));
          }),
        ],
      ),
      body: wide
          ? Row(children: [Expanded(child: ListView(padding: const EdgeInsets.all(16), children: left)), const VerticalDivider(width: 1), Expanded(child: ListView(padding: const EdgeInsets.all(16), children: right))])
          : Pane(children: [...left, const Divider(height: 32), ...right]),
    );
  }

  List<Widget> _statement(App a, Problem p) {
    final img = a.bank.images(p), text = a.bank.statement(p);
    final showText = p.statement != null || asText || img.isEmpty;
    return [
      Text('${diffName[p.diff]} • ${p.tag} • dự kiến ${dur(p.minutes)}${p.page > 0 ? ' • trang PDF ${p.page}' : ''}'),
      const SizedBox(height: 8),
      StatusChips(p.id),
      if (p.needsReview) const Note('Bạn đã đánh dấu bài này cần xem lại đề.', tone: Tone.warn),
      if (p.note.isNotEmpty) Note('Lưu ý về đề: ${p.note}', tone: Tone.warn),
      if (p.cons.isNotEmpty) Note('Ràng buộc: ${p.cons}'),
      if (img.isNotEmpty && text != null) SegmentedButton<bool>(segments: const [ButtonSegment(value: false, label: Text('Ảnh trang sách')), ButtonSegment(value: true, label: Text('Văn bản'))], selected: {showText}, onSelectionChanged: p.statement != null ? null : (s) => setState(() => asText = s.first)),
      if (showText && text != null) ...[
        if (p.statement == null) const Note('Văn bản do máy nhận dạng, công thức và chỉ số có thể sai. Hãy đối chiếu với ảnh trang sách.', tone: Tone.warn),
        Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: SelectableText(text, style: const TextStyle(height: 1.5))),
      ] else if (img.isEmpty)
        Note(p.custom ? 'Chưa có nội dung đề. Bấm nút sửa để thêm.' : 'Chưa có nội dung đề trên máy này. Nhập gói đề trong Cài đặt, hoặc mở sách PDF trang ${p.page}.', tone: Tone.warn),
      if (img.isNotEmpty && !(p.statement == null && asText))
        for (final f in img) Container(color: Colors.white, margin: const EdgeInsets.only(top: 8), child: Image.file(f, errorBuilder: (_, _, _) => const Text('Không đọc được ảnh đề.'))),
      Section('Ví dụ', children: [
        FutureBuilder(
          future: tests,
          builder: (c, s) {
            final l = (s.data ?? const <TestCase>[]).where((t) => t.sample).toList();
            if (s.connectionState != ConnectionState.done) return const LinearProgressIndicator();
            if (l.isEmpty) return const Text('Chưa có ví dụ.');
            return Column(children: [
              for (final t in l) Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: CodeBox(t.input.trimRight())), const SizedBox(width: 8), Expanded(child: CodeBox(t.expected.trimRight()))]),
            ]);
          },
        ),
      ]),
    ];
  }

  List<Widget> _work(App a, Problem p) {
    final r = res;
    return [
      Row(children: [
        Expanded(child: Text('Mã C++ của bạn', style: Theme.of(context).textTheme.titleMedium)),
        TextButton.icon(onPressed: _load, icon: const Icon(Icons.folder_open), label: const Text('Nạp tệp .cpp')),
      ]),
      Container(
        decoration: BoxDecoration(border: Border.all(color: Theme.of(context).colorScheme.outlineVariant), borderRadius: BorderRadius.circular(8)),
        padding: const EdgeInsets.all(8),
        child: TextField(
          key: const Key('source'),
          controller: src,
          minLines: 14,
          maxLines: 30,
          style: mono,
          autocorrect: false,
          enableSuggestions: false,
          smartQuotesType: SmartQuotesType.disabled,
          smartDashesType: SmartDashesType.disabled,
          keyboardType: TextInputType.multiline,
          decoration: const InputDecoration.collapsed(hintText: 'Viết hoặc dán mã C++ tại đây'),
        ),
      ),
      const SizedBox(height: 8),
      Text(
        p.timeLimit == null ? 'Đề không ghi giới hạn thời gian. Đang dùng mặc định 2 giây, ${p.memLimit ?? 256} MB; bạn có thể sửa bằng nút bút chì.' : 'Giới hạn: ${p.timeLimit} ms, ${p.memLimit ?? 256} MB.',
        style: Theme.of(context).textTheme.bodySmall,
      ),
      const SizedBox(height: 8),
      Wrap(spacing: 8, runSpacing: 8, children: [
        FilledButton.icon(onPressed: busy ? null : () => _judge(p), icon: const Icon(Icons.play_arrow), label: Text(busy ? (prog == null ? 'Đang biên dịch…' : 'Đang chạy ca ${prog!.$1 + 1}/${prog!.$2}') : 'Biên dịch và chấm')),
        OutlinedButton(
          onPressed: () => a.store.patch('progress', p.id, {'self': a.progress(p.id)['self'] != true}),
          child: Text(a.progress(p.id)['self'] == true ? 'Bỏ tự đánh dấu' : 'Tự đánh dấu đã làm'),
        ),
      ]),
      if (busy) const Padding(padding: EdgeInsets.only(top: 8), child: LinearProgressIndicator()),
      if (r != null) ResultView(r),
      if (a.passed(p.id)) Section('Câu hỏi hiểu bài', children: [Comprehension(p, key: ValueKey('q${p.id}'))]),
      Section('Gợi ý', children: [
        // Mã đúng mà chưa trả lời câu hỏi thì không tự lộ ý tưởng: đó chính là đáp án.
        if (!hint && !a.understood(p.id))
          OutlinedButton(onPressed: () async {
            if (await confirm(context, 'Xem gợi ý?', 'Hãy thử tự nghĩ ít nhất 10 phút trước. Gợi ý chỉ nói ý tưởng, không có mã.', yes: 'Xem')) setState(() => hint = true);
          }, child: const Text('Xem ý tưởng giải'))
        else if (p.idea.isEmpty)
          const Text('Bài này chưa có gợi ý.')
        else ...[
          SelectableText('Ý tưởng: ${p.idea}.'),
          if (p.cx.isNotEmpty) SelectableText('Độ phức tạp tham khảo: ${p.cx}.'),
        ],
      ]),
      Section('Ghi chú', children: [TextField(controller: note, minLines: 3, maxLines: 10, decoration: const InputDecoration(hintText: 'Lỗi hay mắc, ý tưởng, cần ôn lại…'), onTapOutside: (_) => _save())]),
    ];
  }
}

class ResultView extends StatelessWidget {
  const ResultView(this.r, {super.key});
  final JudgeResult r;
  @override
  Widget build(BuildContext context) {
    final f = r.firstFail, t = f?.test;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Note(
          [
            verdictText[r.verdict]!,
            if (r.total > 0 && r.verdict != Verdict.ce && r.verdict != Verdict.unavailable) 'Qua ${r.passed}/${r.total} ca kiểm thử${r.maxMs > 0 ? ' • chậm nhất ${r.maxMs} ms' : ''}${r.where.isEmpty ? '' : ' • chấm trên ${r.where}'}.',
            if (r.verdict == Verdict.ac) 'Kết luận dựa trên bộ ca kiểm thử của ứng dụng, không phải bộ test gốc của sách. Bạn có thể thêm ca bằng nút bút chì.',
            if (r.message.isNotEmpty && r.verdict != Verdict.ce) r.message,
          ].join('\n'),
          tone: switch (r.verdict) {
            Verdict.ac => Tone.ok,
            Verdict.noData || Verdict.unavailable => Tone.warn,
            _ => Tone.bad,
          },
        ),
        if (r.verdict == Verdict.ce) CodeBox(r.message),
        if (t != null) ...[
          Text(t.sample ? 'Ca sai là ví dụ trong đề:' : (t.custom ? 'Ca sai là ca bạn thêm:' : 'Ca sai đầu tiên (ca số ${r.cases.length}):')),
          const Text('Dữ liệu vào'),
          CodeBox(clip(t.input)),
          Text(r.verdict == Verdict.wa ? 'Đáp án đúng (nếu bài có nhiều đáp án thì đây là một đáp án)' : 'Đáp án đúng'),
          CodeBox(clip(t.expected)),
          const Text('Chương trình của bạn in ra'),
          CodeBox(f!.output),
          if (f.stderr.isNotEmpty) ...[const Text('Thông báo lỗi'), CodeBox(f.stderr)],
        ],
      ],
    );
  }
}

/// Câu hỏi ngắn sau khi mã đã đạt: ý tưởng, độ phức tạp, trường hợp biên.
class Comprehension extends StatefulWidget {
  const Comprehension(this.p, {super.key});
  final Problem p;
  @override
  State<Comprehension> createState() => _ComprehensionState();
}

class _ComprehensionState extends State<Comprehension> {
  List<String>? cxs, ideas;
  String? cx, idea;
  bool shown = false, edgeOk = false, wrong = false;
  final edge = TextEditingController(), free = TextEditingController();

  @override
  void dispose() {
    edge.dispose();
    free.dispose();
    super.dispose();
  }

  void _build(App app) {
    if (ideas != null) return;
    final p = widget.p, r = Random(p.id.hashCode);
    List<String> pick(String right, Iterable<String> pool) {
      final l = pool.where((x) => x.isNotEmpty && x != right).toSet().toList()..shuffle(r);
      return [right, ...l.take(3)]..shuffle(r);
    }

    final others = app.bank.all.where((o) => o.tag != p.tag && !o.custom);
    ideas = p.idea.isEmpty ? [] : pick(p.idea, others.map((o) => o.idea));
    const pool = ['O(1)', 'O(log n)', 'O(n)', 'O(n log n)', 'O(n²)', 'O(2^n)', 'O(√n)', 'O(n³)'];
    // Chỉ lấy các mức khác hẳn, tránh hai lựa chọn cùng nghĩa.
    String norm(String s) => s.toLowerCase().replaceAll('|s|', 'n').replaceAll(' ', '');
    cxs = p.cx.isEmpty ? [] : pick(p.cx, pool.where((x) => !norm(p.cx).contains(norm(x)) && !(x == 'O(n)' && RegExp(r'O\((n ?[+·]|\|s\|)', caseSensitive: false).hasMatch(p.cx))));
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context), p = widget.p;
    if (app.understood(p.id)) {
      return Note('Bạn đã hoàn thành câu hỏi hiểu bài.', tone: Tone.ok, actions: [TextButton(onPressed: () => app.store.patch('progress', p.id, {'quiz': false}), child: const Text('Làm lại'))]);
    }
    _build(app);
    Widget group(String q, List<String> o, String? v, void Function(String?) f) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(padding: const EdgeInsets.only(top: 8), child: Text(q, style: const TextStyle(fontWeight: FontWeight.w600))),
        RadioGroup<String>(groupValue: v, onChanged: f, child: Column(children: [for (final x in o) RadioListTile<String>(contentPadding: EdgeInsets.zero, dense: true, value: x, title: Text(x))])),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (ideas!.isNotEmpty) group('1. Ý tưởng chính của bài này là gì?', ideas!, idea, (v) => setState(() => idea = v)) else TextField(controller: free, minLines: 2, maxLines: 5, decoration: const InputDecoration(labelText: '1. Ý tưởng chính và độ phức tạp của bạn')),
        if (cxs!.isNotEmpty) group('2. Lời giải tham khảo có độ phức tạp nào?', cxs!, cx, (v) => setState(() => cx = v)),
        const Padding(padding: EdgeInsets.only(top: 8, bottom: 6), child: Text('3. Nêu ít nhất một trường hợp biên của bài.', style: TextStyle(fontWeight: FontWeight.w600))),
        TextField(controller: edge, minLines: 2, maxLines: 5, onChanged: (_) => setState(() {}), decoration: const InputDecoration(hintText: 'Viết câu trả lời của bạn trước khi xem gợi ý')),
        const SizedBox(height: 8),
        if (!shown) OutlinedButton(onPressed: edge.text.trim().length < 5 ? null : () => setState(() => shown = true), child: const Text('So với trường hợp biên tham khảo')),
        if (shown) ...[
          Note(p.edge.isEmpty ? 'Bài này chưa có đáp án tham khảo. Hãy tự đối chiếu với đề.' : 'Tham khảo: ${p.edge}.'),
          CheckboxListTile(contentPadding: EdgeInsets.zero, value: edgeOk, onChanged: (v) => setState(() => edgeOk = v!), title: const Text('Tôi đã nêu đúng hoặc đã hiểu các trường hợp này')),
        ],
        if (wrong) const Note('Ý tưởng hoặc độ phức tạp chưa khớp. Đọc lại mã của bạn rồi chọn lại.', tone: Tone.bad),
        const SizedBox(height: 8),
        FilledButton(
          onPressed: (ideas!.isNotEmpty ? idea == null : free.text.trim().isEmpty) || (cxs!.isNotEmpty && cx == null) || !edgeOk
              ? null
              : () {
                  final ok = (ideas!.isEmpty || idea == p.idea) && (cxs!.isEmpty || cx == p.cx);
                  setState(() => wrong = !ok);
                  if (ok) app.store.patch('progress', p.id, {'quiz': true, 'edge': edge.text.trim()});
                },
          child: const Text('Nộp câu trả lời'),
        ),
      ],
    );
  }
}

/// Sửa bài có sẵn (lưu dạng bản vá) hoặc thêm bài mới.
Future<void> editProblem(BuildContext context, Problem? p) => Navigator.push(context, MaterialPageRoute<void>(fullscreenDialog: true, builder: (_) => _Editor(p)));

class _Editor extends StatefulWidget {
  const _Editor(this.p);
  final Problem? p;
  @override
  State<_Editor> createState() => _EditorState();
}

class _EditorState extends State<_Editor> {
  late final p = widget.p;
  late final title = TextEditingController(text: p?.title);
  late final tag = TextEditingController(text: p?.tag);
  late final cons = TextEditingController(text: p?.cons);
  final st = TextEditingController();
  late int diff = p?.diff ?? 2, minutes = p?.minutes ?? 15;
  late int? tl = p?.timeLimit, ml = p?.memLimit;
  late bool review = p?.needsReview ?? false;
  late final tests = [for (final t in p?.customTests ?? const <TestCase>[]) (TextEditingController(text: t.input), TextEditingController(text: t.expected))];
  bool init = false;
  String _orig = '';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (init) return;
    init = true;
    if (p != null) _orig = st.text = AppScope.read(context).bank.statement(p!) ?? '';
  }

  void _save() {
    final app = AppScope.read(context), id = p?.id ?? 'c${newId()}', old = app.store.get('problem', id) ?? const {};
    if (title.text.trim().isEmpty) return toast(context, 'Hãy đặt tên bài.');
    app.store.put('problem', id, {
      ...old,
      if (title.text.trim() != p?.title) 'title': title.text.trim(),
      if (tag.text.trim() != p?.tag) 'tag': tag.text.trim().isEmpty ? 'Khác' : tag.text.trim(),
      if (cons.text.trim() != p?.cons) 'cons': cons.text.trim(),
      if (st.text != _orig) 'statement': st.text,
      if (diff != p?.diff) 'diff': diff,
      if (minutes != p?.minutes) 'minutes': minutes,
      'tl': tl,
      'ml': ml,
      'review': review,
      'tests': [
        for (final t in tests)
          if (t.$1.text.isNotEmpty || t.$2.text.isNotEmpty) TestCase('${t.$1.text.trimRight()}\n', '${t.$2.text.trimRight()}\n', custom: true).toJson(),
      ],
    });
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(p == null ? 'Thêm bài' : 'Sửa ${p!.label}'),
      actions: [
        if (p != null)
          IconButton(
            tooltip: p!.custom ? 'Xóa bài' : 'Khôi phục bản gốc',
            icon: Icon(p!.custom ? Icons.delete_outline : Icons.restore),
            onPressed: () async {
              if (!await confirm(context, p!.custom ? 'Xóa bài này?' : 'Khôi phục bản gốc?', p!.custom ? 'Bài và ca kiểm thử bạn thêm sẽ bị xóa.' : 'Bỏ mọi chỉnh sửa về đề, thời lượng và ca kiểm thử bạn thêm cho bài này.') || !context.mounted) return;
              AppScope.read(context).store.delete('problem', p!.id);
              Navigator.pop(context);
              if (p!.custom) Navigator.maybePop(context);
            },
          ),
        Padding(padding: const EdgeInsets.only(right: 12), child: FilledButton(onPressed: _save, child: const Text('Lưu'))),
      ],
    ),
    body: Pane(
      children: [
        TextField(controller: title, decoration: const InputDecoration(labelText: 'Tên bài')),
        const SizedBox(height: 12),
        Wrap(spacing: 12, runSpacing: 12, crossAxisAlignment: WrapCrossAlignment.center, children: [
          SizedBox(width: 200, child: TextField(controller: tag, decoration: const InputDecoration(labelText: 'Chủ đề'))),
          DropdownButton<int>(value: diff, onChanged: (v) => setState(() => diff = v!), items: [for (final d in diffName.entries) DropdownMenuItem(value: d.key, child: Text(d.value))]),
          NumField('Thời lượng dự kiến', minutes, (v) => minutes = v, min: 3, max: 240, suffix: 'phút', width: 170),
          NumField('Giới hạn thời gian', tl ?? 2000, (v) => tl = v, min: 100, max: 20000, suffix: 'ms', width: 170),
          NumField('Giới hạn bộ nhớ', ml ?? 256, (v) => ml = v, min: 16, max: 1024, suffix: 'MB', width: 160),
        ]),
        CheckboxListTile(contentPadding: EdgeInsets.zero, value: review, onChanged: (v) => setState(() => review = v!), title: const Text('Đánh dấu: đề khó đọc hoặc có vẻ sai, cần xem lại')),
        TextField(controller: cons, minLines: 1, maxLines: 4, decoration: const InputDecoration(labelText: 'Ràng buộc')),
        const SizedBox(height: 12),
        TextField(controller: st, minLines: 6, maxLines: 24, decoration: const InputDecoration(labelText: 'Nội dung đề', alignLabelWithHint: true)),
        Section(
          'Ca kiểm thử của bạn',
          trailing: TextButton.icon(onPressed: () => setState(() => tests.add((TextEditingController(), TextEditingController()))), icon: const Icon(Icons.add), label: const Text('Thêm ca')),
          children: [
            if (tests.isEmpty) Text(p == null ? 'Cần ít nhất một ca thì mới chấm được.' : 'Bài có sẵn ${p!.nTests} ca. Bạn có thể thêm ca riêng.'),
            for (final (i, t) in tests.indexed)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(child: TextField(controller: t.$1, minLines: 2, maxLines: 10, style: mono, decoration: InputDecoration(labelText: 'Vào ${i + 1}'))),
                  const SizedBox(width: 8),
                  Expanded(child: TextField(controller: t.$2, minLines: 2, maxLines: 10, style: mono, decoration: InputDecoration(labelText: 'Ra ${i + 1}'))),
                  IconButton(tooltip: 'Bỏ ca này', onPressed: () => setState(() => tests.removeAt(i)), icon: const Icon(Icons.close)),
                ]),
              ),
          ],
        ),
      ],
    ),
  );
}
