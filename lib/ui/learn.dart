import 'package:material_ui/material_ui.dart';

import '../core/app.dart';
import '../core/lessons.dart';
import 'problems.dart';
import 'widgets.dart';

class LearnPage extends StatelessWidget {
  const LearnPage({super.key});
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Pane(
      children: [
        Text('Thuật toán', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 8),
        for (final (i, l) in lessons.indexed)
          () {
            final p = app.store.get('lesson', l.id) ?? const {};
            return Card(
              child: ListTile(
                leading: CircleAvatar(child: Text('${i + 1}')),
                title: Text(l.title),
                subtitle: Text('${p['read'] == true ? 'Đã học' : 'Chưa học'} • ${p['score'] == null ? 'Chưa làm quiz' : 'Quiz ${p['score']}/${l.quiz.length}'}'),
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  if (p['read'] == true && p['quiz'] == true) Icon(Icons.check_circle, color: Theme.of(context).colorScheme.primary),
                  TextButton(onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => QuizPage(l.id))), child: const Text('Quiz')),
                ]),
                onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => LessonPage(l.id))),
              ),
            );
          }(),
      ],
    );
  }
}

class LessonPage extends StatelessWidget {
  const LessonPage(this.id, {super.key});
  final String id;
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context), l = lessons.firstWhere((x) => x.id == id), read = app.store.get('lesson', id)?['read'] == true;
    final rel = app.bank.all.where((p) => l.tags.contains(p.tag)).toList()..sort((a, b) => a.diff - b.diff);
    final todo = rel.where((p) => !app.problemDone(p.id)).take(6).toList();
    return Scaffold(
      appBar: AppBar(title: Text(l.title)),
      body: Pane(
        width: 760,
        children: [
          SelectableText(l.body, style: const TextStyle(fontSize: 16, height: 1.6)),
          const SizedBox(height: 12),
          CodeBox(l.code),
          const SizedBox(height: 16),
          Wrap(spacing: 8, runSpacing: 8, children: [
            FilledButton(onPressed: read ? null : () => app.store.patch('lesson', id, {'read': true}), child: Text(read ? 'Đã học xong' : 'Đánh dấu đã học')),
            OutlinedButton(onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => QuizPage(id))), child: const Text('Làm quiz')),
          ]),
          if (todo.isNotEmpty)
            Section('Bài nên làm tiếp', children: [
              for (final p in todo) ListTile(contentPadding: EdgeInsets.zero, title: Text(p.label), subtitle: Text('${p.tag} • độ khó ${p.diff}'), onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => ProblemPage(p.id)))),
            ]),
        ],
      ),
    );
  }
}

class QuizPage extends StatefulWidget {
  const QuizPage(this.id, {super.key});
  final String id;
  @override
  State<QuizPage> createState() => _QuizPageState();
}

class _QuizPageState extends State<QuizPage> {
  late final l = lessons.firstWhere((x) => x.id == widget.id);
  late List<int?> a = List.filled(l.quiz.length, null);
  bool done = false;
  int get score => [for (final (i, q) in l.quiz.indexed) if (a[i] == q.answer) 1].length;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context), k = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text('Quiz: ${l.title}')),
      body: Pane(
        width: 760,
        children: [
          for (final (i, q) in l.quiz.indexed)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${i + 1}. ${q.q}', style: const TextStyle(fontWeight: FontWeight.w600)),
                    RadioGroup<int>(
                      groupValue: a[i],
                      onChanged: (v) {
                        if (!done) setState(() => a[i] = v);
                      },
                      child: Column(children: [
                        for (final (j, o) in q.options.indexed)
                          RadioListTile<int>(
                            contentPadding: EdgeInsets.zero,
                            dense: true,
                            value: j,
                            title: Text(o),
                            secondary: !done ? null : (j == q.answer ? Icon(Icons.check, color: k.primary) : (a[i] == j ? Icon(Icons.close, color: k.error) : null)),
                          ),
                      ]),
                    ),
                    if (done) Text(q.why),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 8),
          if (!done)
            FilledButton(
              onPressed: a.contains(null)
                  ? null
                  : () {
                      setState(() => done = true);
                      final best = app.store.get('lesson', l.id)?['score'] as int? ?? 0;
                      app.store.patch('lesson', l.id, {'score': score > best ? score : best, if (score >= 4) 'quiz': true});
                    },
              child: Text(a.contains(null) ? 'Còn ${a.where((x) => x == null).length} câu' : 'Nộp bài'),
            )
          else
            Note(
              'Bạn đúng $score/${l.quiz.length} câu. ${score >= 4 ? 'Đạt.' : 'Cần ít nhất 4 câu đúng để hoàn thành. Đọc lại phần giải thích rồi làm lại.'}',
              tone: score >= 4 ? Tone.ok : Tone.warn,
              actions: [
                OutlinedButton(
                  onPressed: () => setState(() {
                    done = false;
                    a = List.filled(l.quiz.length, null);
                  }),
                  child: const Text('Làm lại'),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
