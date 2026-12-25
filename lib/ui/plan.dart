import 'package:material_ui/material_ui.dart';

import '../core/app.dart';
import '../core/planner.dart';
import '../core/time.dart';
import 'guitar.dart';
import 'learn.dart';
import 'onboarding.dart';
import 'problems.dart';
import 'widgets.dart';

void openBlock(BuildContext c, Block b) {
  final Widget? w = switch (b.kind) {
    'problem' => ProblemPage(b.ref),
    'lesson' => LessonPage(b.ref),
    'quiz' => QuizPage(b.ref),
    'guitar' => const Scaffold(body: SafeArea(child: GuitarPage(standalone: true))),
    _ => null,
  };
  if (w != null) Navigator.push(c, MaterialPageRoute<void>(builder: (_) => w));
}

class BlockTile extends StatelessWidget {
  const BlockTile(this.b, {super.key});
  final Block b;
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    if (b.kind == 'break') {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 16),
        child: Row(children: [const Icon(Icons.coffee, size: 16), const SizedBox(width: 12), Flexible(child: Text('${hm(b.start)}–${hm(b.end)}  Nghỉ ${b.minutes} phút', style: Theme.of(context).textTheme.bodySmall))]),
      );
    }
    final (ic, col, name) = stateLook(context, app.stateOf(b));
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 3),
      child: ListTile(
        leading: Icon(kindIcon[b.kind]),
        title: Text(b.title + (b.part.isEmpty ? '' : ' (phần ${b.part})')),
        subtitle: Text('${hm(b.start)}–${hm(b.end)} • ${dur(b.minutes)} • $name'),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(ic, color: col),
            PopupMenuButton<int>(
              itemBuilder: (_) => const [PopupMenuItem(value: 0, child: Text('Đổi giờ / thời lượng')), PopupMenuItem(value: 1, child: Text('Bỏ khỏi lịch'))],
              onSelected: (v) async {
                if (v == 0) return moveBlock(context, b);
                if (await confirm(context, 'Bỏ khỏi lịch?', '"${b.title}" sẽ không còn trong lịch đã xác nhận, nhưng vẫn nằm trong danh sách việc chưa xong.')) app.store.delete('block', b.id);
              },
            ),
          ],
        ),
        onTap: () => openBlock(context, b),
      ),
    );
  }
}

Future<void> moveBlock(BuildContext context, Block b) async {
  final app = AppScope.read(context);
  var day = dayOf(b.start), from = hm(b.start), len = b.minutes;
  await showDialog<void>(
    context: context,
    builder: (c) => StatefulBuilder(
      builder: (c, set) {
        final s = at(day, minutesOf(from));
        final why = app.moveProblem(b, s, len);
        return AlertDialog(
          title: const Text('Đổi giờ'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              PickTile('Ngày', dayLabel(day), () async {
                final d = await pickDate(c, day);
                if (d != null) set(() => day = dayOf(d));
              }, icon: Icons.event),
              PickTile('Bắt đầu', from, () async {
                final t = await pickTime(c, from);
                if (t != null) set(() => from = t);
              }),
              NumField('Thời lượng', len, (v) => set(() => len = v), min: 5, max: 240, suffix: 'phút'),
              if (why != null) Note(why, tone: Tone.bad),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c), child: const Text('Hủy')),
            FilledButton(
              onPressed: why != null
                  ? null
                  : () {
                      b.start = s;
                      b.end = s.add(Duration(minutes: len));
                      for (final o in app.blocks.where((o) => o.kind == 'break' && o.span.overlaps(b.span))) {
                        app.store.delete('block', o.id);
                      }
                      app.store.put('block', b.id, b.toJson());
                      Navigator.pop(c);
                    },
              child: const Text('Lưu'),
            ),
          ],
        );
      },
    ),
  );
}

/// Đề xuất lịch: chỉ ghi khi người dùng bấm xác nhận.
Future<void> showProposal(BuildContext context, {bool first = false}) async {
  final app = AppScope.read(context);
  final plan = app.propose();
  await Navigator.push(context, MaterialPageRoute<void>(fullscreenDialog: true, builder: (_) => _Proposal(app, plan, first)));
}

class _Proposal extends StatelessWidget {
  const _Proposal(this.app, this.plan, this.first);
  final App app;
  final Plan plan;
  final bool first;
  @override
  Widget build(BuildContext context) {
    final perDay = [for (var i = 0; i < app.days; i++) [for (final b in plan.blocks) if (app.studyDay(b.start) == addDays(app.startDay, i)) b]];
    final over = plan.overflow;
    return Scaffold(
      appBar: AppBar(title: Text(first ? 'Đề xuất lịch 13 ngày' : 'Đề xuất lịch mới')),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: OverflowBar(
            alignment: MainAxisAlignment.end,
            overflowAlignment: OverflowBarAlignment.end,
            spacing: 8,
            children: [
              TextButton(onPressed: () => Navigator.pop(context), child: Text(first ? 'Để sau' : 'Giữ lịch cũ')),
              FilledButton(
                onPressed: plan.blocks.isEmpty
                    ? null
                    : () {
                        app.applyPlan(plan);
                        app.notice.value = 'Đã lưu lịch mới.';
                        Navigator.pop(context);
                      },
                child: const Text('Xác nhận lịch này'),
              ),
            ],
          ),
        ),
      ),
      body: Pane(
        children: [
          if (!first) const Text('Lịch hiện tại chưa bị thay đổi. Việc đã xong được giữ nguyên, phần còn lại được xếp lại từ bây giờ.'),
          if (plan.blocks.isEmpty)
            Note(
              'Chưa xác nhận được vì lịch đề xuất đang trống. ${app.emptyPlanReason()}',
              tone: Tone.bad,
              actions: [
                if (over.isNotEmpty)
                  FilledButton(
                    onPressed: () {
                      app.extendPlan(7);
                      Navigator.pushReplacement(context, MaterialPageRoute<void>(fullscreenDialog: true, builder: (_) => _Proposal(app, app.propose(), first)));
                    },
                    child: const Text('Thêm 7 ngày rồi xếp lại'),
                  ),
              ],
            )
          else if (over.isEmpty)
            const Note('Xếp đủ mọi việc còn lại, không đè lên lớp học thêm và giờ ngủ.', tone: Tone.ok)
          else
            Note(
              'Không đủ thời gian cho ${over.length} việc (khoảng ${dur(plan.overflowMinutes)}): ${over.where((t) => t.kind == 'problem').length} bài C++, ${over.where((t) => t.kind != 'problem').length} việc khác.\n'
              'Bạn có thể: tăng thời gian rảnh, giảm thời lượng dự kiến của bài, thêm số ngày trong Cài đặt, hoặc chấp nhận để lại các việc này.',
              tone: Tone.warn,
            ),
          for (var i = 0; i < app.days; i++)
            if (!addDays(app.startDay, i).isBefore(app.studyDay(app.now)))
              Card(
                child: ExpansionTile(
                  title: Text('Ngày ${i + 1} • ${dayLabel(addDays(app.startDay, i))}'),
                  subtitle: Text(
                    perDay[i].isEmpty
                        ? 'Không có khung giờ dùng được'
                        : '${perDay[i].where((b) => b.kind == 'problem').map((b) => b.ref).toSet().length} bài • ${dur(perDay[i].fold(0, (s, b) => s + b.minutes))} / rảnh ${dur(plan.capacity[i])}',
                  ),
                  children: [
                    for (final b in perDay[i])
                      ListTile(dense: true, leading: Icon(kindIcon[b.kind], size: 18), title: Text(b.title + (b.part.isEmpty ? '' : ' (phần ${b.part})')), trailing: Text('${hm(b.start)}–${hm(b.end)}')),
                  ],
                ),
              ),
          if (over.isNotEmpty)
            Card(
              child: ExpansionTile(title: Text('Chưa xếp được (${over.length})'), children: [for (final t in over) ListTile(dense: true, title: Text(t.title.split('\u0000')[0]), trailing: Text(dur(t.minutes)))]),
            ),
        ],
      ),
    );
  }
}

class PlanPage extends StatefulWidget {
  const PlanPage({super.key});
  @override
  State<PlanPage> createState() => _PlanPageState();
}

class _PlanPageState extends State<PlanPage> {
  int? _day;
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context), today = app.studyDay(app.now);
    final day = (_day ?? today.difference(app.startDay).inHours ~/ 24).clamp(0, app.days - 1);
    final d = addDays(app.startDay, day), l = app.blocksOn(d);
    final busy = [for (final e in app.busyRecords) if (e.value['date'] == dayKey(d)) e];
    return Pane(
      children: [
        Row(
          children: [
            Expanded(child: Text('Lịch ${app.days} ngày', style: Theme.of(context).textTheme.headlineSmall)),
            FilledButton.tonalIcon(onPressed: () => showProposal(context, first: app.blocks.isEmpty), icon: const Icon(Icons.auto_fix_high), label: Text(app.blocks.isEmpty ? 'Tạo lịch' : 'Đề xuất lại')),
          ],
        ),
        PlanAlerts(app),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (var i = 0; i < app.days; i++)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: Text(() {
                      final x = app.blocksOn(addDays(app.startDay, i)).where((b) => b.kind != 'break').toList();
                      return 'N${i + 1}${x.isEmpty ? '' : '  ${x.where(app.isDone).length}/${x.length}'}';
                    }()),
                    selected: i == day,
                    onSelected: (_) => setState(() => _day = i),
                  ),
                ),
            ],
          ),
        ),
        Section(
          'Ngày ${day + 1} • ${dayLabel(d)}',
          children: [
            for (final e in busy)
              ListTile(
                dense: true,
                leading: const Icon(Icons.school),
                title: Text(e.value['name'] as String),
                subtitle: Text('${e.value['from']}–${e.value['to']} (không xếp việc)'),
                onTap: () => editBusy(context, d, e),
              ),
            if (l.isEmpty) const Text('Chưa có việc nào trong ngày này.'),
            for (final b in l) BlockTile(b),
          ],
        ),
        Section('Lớp học thêm và giờ bận', children: [BusyEditor(first: d)]),
      ],
    );
  }
}

/// Cảnh báo trễ và trùng lịch. Chỉ đề xuất, không tự đổi lịch đã xác nhận.
class PlanAlerts extends StatelessWidget {
  const PlanAlerts(this.app, {super.key});
  final App app;
  @override
  Widget build(BuildContext context) {
    final late = app.lateBlocks, bad = app.conflicts;
    return Column(
      children: [
        if (app.blocks.isEmpty) Note('Chưa có lịch. Hãy xem đề xuất rồi xác nhận.', actions: [FilledButton(onPressed: () => showProposal(context, first: true), child: const Text('Xem đề xuất'))]),
        if (bad.isNotEmpty)
          Note('${bad.length} khung sắp tới bị trùng: ${bad.first.$1.title} (${dayLabel(bad.first.$1.start)} ${hm(bad.first.$1.start)}) – ${bad.first.$2}.', tone: Tone.bad, actions: [FilledButton(onPressed: () => showProposal(context), child: const Text('Xem lịch mới'))]),
        if (late.isNotEmpty)
          Note(
            'Bạn đang trễ ${late.length} việc (${dur(late.fold(0, (s, b) => s + b.minutes))}). Có muốn xem một lịch mới thực tế hơn không? Lịch cũ chỉ đổi khi bạn xác nhận.',
            tone: Tone.warn,
            actions: [FilledButton(onPressed: () => showProposal(context), child: const Text('Xem lịch mới'))],
          ),
      ],
    );
  }
}
