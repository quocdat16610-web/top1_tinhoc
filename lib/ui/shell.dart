import 'package:material_ui/material_ui.dart';

import '../core/app.dart';
import '../core/time.dart';
import 'guitar.dart';
import 'learn.dart';
import 'plan.dart';
import 'problems.dart';
import 'settings.dart';
import 'record.dart';
import 'widgets.dart';

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int tab = 0;
  App? _app;
  static const _tabs = [
    (Icons.today, 'Hôm nay'), (Icons.calendar_month, 'Lịch'), (Icons.code, 'Bài C++'),
    (Icons.school, 'Thuật toán'), (Icons.music_note, 'Guitar'), (Icons.settings, 'Cài đặt'), //
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final a = AppScope.read(context);
    if (_app != a) {
      _app?.notice.removeListener(_notice);
      _app = a..notice.addListener(_notice);
    }
  }

  void _notice() {
    final s = _app?.notice.value;
    if (s == null || !mounted) return;
    toast(context, s);
    _app!.notice.value = null;
  }

  @override
  void dispose() {
    _app?.notice.removeListener(_notice);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final wide = MediaQuery.sizeOf(context).width >= 760;
    final page = switch (tab) {
      0 => const TodayPage(),
      1 => const PlanPage(),
      2 => const ProblemList(),
      3 => const LearnPage(),
      4 => const GuitarPage(),
      _ => const SettingsPage(),
    };
    final body = Column(
      children: [
        if (app.sync.otherSchedule != null) Padding(padding: const EdgeInsets.symmetric(horizontal: 12), child: ScheduleChoice(app)),
        LockBanner(app),
        RecordBar(app),
        CameraBar(app),
        Expanded(child: page),
      ],
    );
    return Scaffold(
      body: SafeArea(
        child: wide
            ? Row(
                children: [
                  NavigationRail(
                    selectedIndex: tab,
                    onDestinationSelected: (i) => setState(() => tab = i),
                    labelType: NavigationRailLabelType.all,
                    destinations: [for (final t in _tabs) NavigationRailDestination(icon: Icon(t.$1), label: Text(t.$2))],
                  ),
                  const VerticalDivider(width: 1),
                  Expanded(child: body),
                ],
              )
            : body,
      ),
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: tab,
              onDestinationSelected: (i) => setState(() => tab = i),
              labelBehavior: NavigationDestinationLabelBehavior.onlyShowSelected,
              destinations: [for (final t in _tabs) NavigationDestination(icon: Icon(t.$1), label: t.$2)],
            ),
    );
  }
}

/// Trạng thái khóa thật, kèm lối thoát an toàn.
class LockBanner extends StatelessWidget {
  const LockBanner(this.app, {super.key});
  final App app;
  @override
  Widget build(BuildContext context) {
    final l = app.lock, w = app.lockWarning;
    if (l == null && w == null) return const SizedBox.shrink();
    final n = app.blockedApps().length;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Column(
        children: [
          if (l != null)
            Note(
              app.suspendedByCall
                  ? 'Đang có cuộc gọi đến: tạm mở khóa trên cả hai máy. Kết thúc cuộc gọi sẽ khóa lại nếu "${l.title}" vẫn chưa xong.'
                  : n == 0
                  ? 'Quá hạn "${l.title}", nhưng máy này chưa chọn ứng dụng nào để khóa.'
                  : 'Quá hạn "${l.title}". $n ứng dụng đã chọn trên máy này bị khóa tới khi xong việc, muộn nhất ${hm(l.until)}.',
              tone: Tone.warn,
              actions: [
                FilledButton(
                  onPressed: () {
                    final b = app.blocks.where((b) => b.id == l.id).firstOrNull;
                    if (b != null) openBlock(context, b);
                  },
                  child: const Text('Làm ngay'),
                ),
                OutlinedButton(onPressed: () => showProposal(context), child: const Text('Xem lịch mới')),
                TextButton(
                  onPressed: () async {
                    if (await confirm(context, 'Thoát khẩn cấp?', 'Tạm dừng khóa 60 phút trên cả hai máy.')) app.emergencyExit();
                  },
                  child: const Text('Thoát khẩn cấp'),
                ),
              ],
            ),
          if (w != null) Note(w, tone: Tone.bad),
        ],
      ),
    );
  }
}

/// Thanh luôn hiện khi camera bật, có nút tắt ngay.
class CameraBar extends StatelessWidget {
  const CameraBar(this.app, {super.key});
  final App app;
  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: app.camera,
    builder: (c, v, _) => !v.on
        ? const SizedBox.shrink()
        : Material(
            color: Theme.of(c).colorScheme.secondaryContainer,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Icon(v.live ? Icons.videocam : Icons.videocam_off_outlined, size: 20),
                  Text(v.live ? 'Camera đang bật • ${v.text}${v.confidence > 0 ? ' (độ tin cậy ${(v.confidence * 100).round()}%)' : ''}' : 'Nhắc tập trung • ${v.text}'),
                  if (v.paused)
                    OutlinedButton(onPressed: app.cameraResume, child: const Text('Nhắc lại từ bây giờ'))
                  else if (v.live)
                    MenuAnchor(
                      builder: (_, m, _) => OutlinedButton(onPressed: () => m.isOpen ? m.close() : m.open(), child: const Text('Đang viết ra giấy / bận việc khác')),
                      menuChildren: [
                        for (final n in const [15, 30]) MenuItemButton(onPressed: () => app.cameraPause(n), child: Text('Tạm nghỉ $n phút')),
                      ],
                    ),
                  FilledButton(onPressed: app.cameraOff, child: Text(v.live ? 'Tắt camera' : 'Tắt nhắc')),
                ],
              ),
            ),
          ),
  );
}

String _mins(int s) => s < 60 ? 'dưới 1 phút' : dur(s ~/ 60);

class TodayPage extends StatelessWidget {
  const TodayPage({super.key});
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context), t = Theme.of(context).textTheme;
    final day = app.studyDay(app.now), l = app.blocksOn(day), work = l.where((b) => b.kind != 'break').toList();
    final done = work.where(app.isDone).length;
    final all = app.bank.all, ac = all.where((p) => app.passed(p.id)).length, self = all.where((p) => !app.passed(p.id) && app.problemDone(p.id)).length;
    final doing = all.where((p) => !app.problemDone(p.id) && app.progress(p.id)['tries'] != null).length, und = all.where((p) => app.understood(p.id)).length;
    final n = day.difference(app.startDay).inHours ~/ 24 + 1;
    final next = work.where((b) => !app.isDone(b)).firstOrNull;
    return Pane(
      children: [
        Text(n >= 1 && n <= app.days ? 'Ngày $n/${app.days} • ${dayLabel(day)}' : dayLabel(day), style: t.headlineSmall),
        if (app.store.loadWarning != null) Note(app.store.loadWarning!, tone: Tone.bad),
        PlanAlerts(app),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => Scaffold(appBar: AppBar(title: const Text('Quay video học')), body: const RecordPage()))),
            icon: const Icon(Icons.movie_creation_outlined),
            label: const Text('Quay video học'),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            _Stat('Hôm nay', '$done/${work.length}', work.isEmpty ? 0 : done / work.length),
            _Stat('Mã chạy đúng', '$ac/${all.length}', ac / all.length),
            _Stat('Đang làm', '$doing', doing / all.length),
            _Stat('Chưa làm', '${all.length - ac - self - doing}', (all.length - ac - self - doing) / all.length),
            _Stat('Đã hiểu bài', '$und', und / all.length),
            if (self > 0) _Stat('Tự đánh dấu', '$self', self / all.length),
          ],
        ),
        if (app.playedToday case final m when m.isNotEmpty)
          Note(
            'Trong giờ học hôm nay, máy này đã mở ứng dụng giải trí ${_mins(m.values.fold(0, (a, b) => a + b))}: '
            '${[for (final e in m.entries.toList()..sort((a, b) => b.value - a.value)) '${e.key} ${_mins(e.value)}'].join(', ')}.',
            tone: Tone.warn,
          ),
        if (next != null) Section('Việc tiếp theo', children: [BlockTile(next)]),
        Section(
          'Lịch hôm nay',
          trailing: !app.camera.value.on && app.local['camAsk'] == true ? TextButton.icon(onPressed: app.cameraOn, icon: const Icon(Icons.videocam_outlined), label: const Text('Bật nhắc tập trung')) : null,
          children: [if (l.isEmpty) const Text('Hôm nay chưa có việc trong lịch.'), for (final b in l) BlockTile(b)],
        ),
        Section(
          'Tiến độ từng ngày',
          children: [
            for (var i = 0; i < app.days; i++)
              () {
                final x = app.blocksOn(addDays(app.startDay, i)).where((b) => b.kind != 'break').toList();
                final k = x.where(app.isDone).length;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    children: [
                      SizedBox(width: 64, child: Text('Ngày ${i + 1}')),
                      Expanded(child: LinearProgressIndicator(value: x.isEmpty ? 0 : k / x.length, minHeight: 8, borderRadius: BorderRadius.circular(4))),
                      SizedBox(width: 60, child: Text('$k/${x.length}', textAlign: TextAlign.end)),
                    ],
                  ),
                );
              }(),
          ],
        ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value, this.p);
  final String label, value;
  final double p;
  @override
  Widget build(BuildContext context) => Container(
    width: 132,
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: Theme.of(context).colorScheme.surfaceContainer, borderRadius: BorderRadius.circular(12)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(value, style: Theme.of(context).textTheme.titleLarge),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 6),
        LinearProgressIndicator(value: p.clamp(0, 1)),
      ],
    ),
  );
}
