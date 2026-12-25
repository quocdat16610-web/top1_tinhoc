import 'package:material_ui/material_ui.dart';

import '../core/app.dart';
import '../core/store.dart';
import '../core/time.dart';
import 'plan.dart';
import 'settings.dart';
import 'widgets.dart';

class Onboarding extends StatefulWidget {
  const Onboarding({super.key});
  @override
  State<Onboarding> createState() => _OnboardingState();
}

class _OnboardingState extends State<Onboarding> {
  int step = 0;
  DateTime start = dayOf(DateTime.now());
  String wake = '06:00', sleep = '23:00';
  int free = 240;
  final byDay = <String, int>{};

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final days = [for (var i = 0; i < 13; i++) addDays(start, i)];
    final steps = [
      Step(
        title: const Text('Ngày bắt đầu và giờ ngủ'),
        content: Column(
          children: [
            PickTile('Ngày bắt đầu kế hoạch 13 ngày', dayLabel(start), () async {
              final d = await pickDate(context, start);
              if (d != null) setState(() => start = dayOf(d));
            }, icon: Icons.event),
            PickTile('Giờ dậy', wake, () async {
              final t = await pickTime(context, wake);
              if (t != null) setState(() => wake = t);
            }, icon: Icons.wb_sunny_outlined),
            PickTile('Giờ đi ngủ', sleep, () async {
              final t = await pickTime(context, sleep);
              if (t != null) setState(() => sleep = t);
            }, icon: Icons.bedtime_outlined),
          ],
        ),
      ),
      Step(
        title: const Text('Thời gian rảnh để học mỗi ngày'),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Tính cả giờ nghỉ ngắn. 200 bài, 13 bài thuật toán và guitar cần khoảng 5 giờ 30 phút mỗi ngày. Nếu bạn có ít hơn, ứng dụng sẽ nói rõ phần nào không kịp.'),
            const SizedBox(height: 12),
            NumField('Mặc định', free, (v) => setState(() => free = v), max: 960, suffix: 'phút'),
            const SizedBox(height: 12),
            const Text('Ngày nào khác thì sửa riêng:'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 12,
              children: [
                for (final d in days)
                  NumField(dayLabel(d), byDay[dayKey(d)] ?? free, (v) => v == free ? byDay.remove(dayKey(d)) : byDay[dayKey(d)] = v, max: 960, suffix: 'phút', key: ValueKey('$d$free'), width: 160),
              ],
            ),
          ],
        ),
      ),
      Step(
        title: const Text('Lịch học thêm và giờ bận'),
        content: BusyEditor(first: start),
      ),
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('Thiết lập lần đầu')),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Note('Đã có lịch ở máy kia? Ghép nối để lấy lịch sang, không cần nhập lại.', actions: [
                FilledButton.tonal(
                  onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => Scaffold(appBar: AppBar(title: const Text('Ghép nối')), body: const PairSettings(fromSetup: true)))),
                  child: const Text('Ghép nối và lấy lịch'),
                ),
              ]),
            ),
            Expanded(child: Stepper(
            currentStep: step,
            onStepTapped: (i) => setState(() => step = i),
            steps: steps,
            onStepCancel: step == 0 ? null : () => setState(() => step--),
            onStepContinue: () {
              if (step < steps.length - 1) return setState(() => step++);
              app.set({'start': dayKey(start), 'days': 13, 'wake': wake, 'sleep': sleep, 'free': free, 'freeBy': byDay});
            },
            controlsBuilder: (c, d) => Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Wrap(
                spacing: 8,
                children: [
                  FilledButton(onPressed: d.onStepContinue, child: Text(step == steps.length - 1 ? 'Xong, xem đề xuất lịch' : 'Tiếp tục')),
                  if (step > 0) TextButton(onPressed: d.onStepCancel, child: const Text('Quay lại')),
                ],
              ),
            ),
          )),
          ]),
        ),
      ),
    );
  }
}

/// Danh sách lịch học thêm (theo từng ngày) và khung giờ bận khác.
class BusyEditor extends StatelessWidget {
  const BusyEditor({super.key, required this.first});
  final DateTime first;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context), l = app.busyRecords;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (l.isEmpty) const Text('Chưa có mục nào. Kế hoạch sẽ không bao giờ xếp việc đè lên các khung giờ bạn thêm ở đây.'),
        for (final e in l)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(app.store.get('class', e.key) != null ? Icons.school : Icons.block),
            title: Text(e.value['name'] as String),
            subtitle: Text('${dayLabel(parseDay(e.value['date'] as String))} • ${e.value['from']}–${e.value['to']}'),
            onTap: () => editBusy(context, first, e),
            trailing: IconButton(
              tooltip: 'Xóa',
              icon: const Icon(Icons.delete_outline),
              onPressed: () => app.store
                ..delete('class', e.key)
                ..delete('off', e.key),
            ),
          ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilledButton.tonalIcon(onPressed: () => editBusy(context, first, null), icon: const Icon(Icons.school), label: const Text('Thêm lớp học thêm')),
            OutlinedButton.icon(onPressed: () => editBusy(context, first, null, off: true), icon: const Icon(Icons.block), label: const Text('Thêm giờ/ngày bận')),
          ],
        ),
      ],
    );
  }
}

Future<void> editBusy(BuildContext context, DateTime first, MapEntry<String, Rec>? old, {bool off = false}) async {
  final app = AppScope.read(context);
  final isOff = old == null ? off : app.store.get('off', old.key) != null;
  var date = old == null ? first : parseDay(old.value['date'] as String);
  var from = old?.value['from'] as String? ?? (isOff ? '00:00' : '17:30'), to = old?.value['to'] as String? ?? (isOff ? '23:59' : '19:30');
  var repeat = false;
  final name = TextEditingController(text: old?.value['name'] as String? ?? (isOff ? 'Bận' : ''));
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => StatefulBuilder(
      builder: (c, set) => AlertDialog(
        title: Text(isOff ? 'Ngày/khung giờ không học' : 'Lớp học thêm'),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: TextField(controller: name, decoration: InputDecoration(labelText: isOff ? 'Lý do' : 'Tên lớp (ví dụ: Toán thầy An)')),
                ),
                PickTile('Ngày', dayLabel(date), () async {
                  final d = await pickDate(c, date);
                  if (d != null) set(() => date = dayOf(d));
                }, icon: Icons.event),
                PickTile('Bắt đầu', from, () async {
                  final t = await pickTime(c, from);
                  if (t != null) set(() => from = t);
                }),
                PickTile('Kết thúc', to, () async {
                  final t = await pickTime(c, to);
                  if (t != null) set(() => to = t);
                }),
                if (minutesOf(to) <= minutesOf(from)) const Text('Kết thúc trước giờ bắt đầu: hiểu là kéo sang ngày hôm sau.'),
                if (old == null) CheckboxListTile(contentPadding: EdgeInsets.zero, value: repeat, onChanged: (v) => set(() => repeat = v!), title: const Text('Lặp lại tuần sau (trong 13 ngày)')),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Hủy')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Lưu')),
        ],
      ),
    ),
  );
  if (ok == true) {
    final n = name.text.trim();
    for (final d in [date, if (repeat) addDays(date, 7)]) {
      app.store.put(isOff ? 'off' : 'class', old?.key ?? newId(), {'date': dayKey(d), 'from': from, 'to': to, 'name': n.isEmpty ? (isOff ? 'Bận' : 'Học thêm') : n});
    }
    if (context.mounted && app.conflicts.isNotEmpty) {
      toast(context, 'Lịch đã xác nhận có ${app.conflicts.length} khung bị trùng. Mở tab Lịch để xem đề xuất mới.');
    }
  }
}

/// Mở đề xuất ngay sau khi thiết lập.
Future<void> firstPlan(BuildContext c) => showProposal(c, first: true);
