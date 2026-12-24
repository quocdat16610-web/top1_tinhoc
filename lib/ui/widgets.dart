import 'package:material_ui/material_ui.dart';

import '../core/app.dart';
import '../core/time.dart';

const mono = TextStyle(fontFamily: 'Consolas', fontFamilyFallback: ['Cascadia Mono', 'DejaVu Sans Mono', 'monospace'], fontSize: 13, height: 1.35);

void toast(BuildContext c, String s) => ScaffoldMessenger.of(c)
  ..clearSnackBars()
  ..showSnackBar(SnackBar(content: Text(s), behavior: SnackBarBehavior.floating));

Future<bool> confirm(BuildContext c, String title, String body, {String yes = 'Đồng ý', String no = 'Không'}) async =>
    await showDialog<bool>(
      context: c,
      builder: (c) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(child: Text(body)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(no)),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(yes)),
        ],
      ),
    ) ??
    false;

/// Khung trang có bề rộng dễ đọc trên cả điện thoại và máy tính.
class Pane extends StatelessWidget {
  const Pane({super.key, required this.children, this.width = 860});
  final List<Widget> children;
  final double width;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (c, k) {
      final side = k.maxWidth > width + 32 ? (k.maxWidth - width) / 2 : 16.0;
      return ListView(padding: EdgeInsets.fromLTRB(side, 12, side, 32), children: children);
    },
  );
}

class Section extends StatelessWidget {
  const Section(this.title, {super.key, this.children = const [], this.trailing});
  final String title;
  final List<Widget> children;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [Expanded(child: Text(title, style: Theme.of(context).textTheme.titleMedium)), ?trailing]),
        const SizedBox(height: 8),
        ...children,
      ],
    ),
  );
}

enum Tone { info, warn, ok, bad }

class Note extends StatelessWidget {
  const Note(this.text, {super.key, this.tone = Tone.info, this.actions = const []});
  final String text;
  final Tone tone;
  final List<Widget> actions;
  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final (bg, fg, ic) = switch (tone) {
      Tone.info => (s.surfaceContainerHigh, s.onSurface, Icons.info_outline),
      Tone.warn when s.brightness == Brightness.light => (const Color(0xFFFFE7B8), const Color(0xFF3F2E00), Icons.warning_amber),
      Tone.warn => (const Color(0xFF574500), const Color(0xFFFFE7B8), Icons.warning_amber),
      Tone.ok => (s.primaryContainer, s.onPrimaryContainer, Icons.check_circle_outline),
      Tone.bad => (s.errorContainer, s.onErrorContainer, Icons.error_outline),
    };
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(ic, color: fg, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SelectableText(text, style: TextStyle(color: fg)),
                if (actions.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Wrap(spacing: 8, runSpacing: 8, children: actions)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class CodeBox extends StatelessWidget {
  const CodeBox(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    margin: const EdgeInsets.symmetric(vertical: 4),
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(color: Theme.of(context).colorScheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(8)),
    child: SelectableText(text.isEmpty ? '(trống)' : text, style: mono),
  );
}

(IconData, Color, String) stateLook(BuildContext c, BlockState s) {
  final k = Theme.of(c).colorScheme;
  return switch (s) {
    BlockState.done => (Icons.check_circle, k.primary, 'Hoàn thành'),
    BlockState.doing => (Icons.timelapse, k.tertiary, 'Đang làm'),
    BlockState.missed => (Icons.error, k.error, 'Trễ'),
    BlockState.todo => (Icons.radio_button_unchecked, k.outline, 'Chưa làm'),
  };
}

const kindIcon = {'problem': Icons.code, 'lesson': Icons.menu_book, 'quiz': Icons.quiz, 'guitar': Icons.music_note, 'break': Icons.coffee};

/// Ô chọn giờ/ngày dùng chung.
class PickTile extends StatelessWidget {
  const PickTile(this.label, this.value, this.onTap, {super.key, this.icon = Icons.schedule});
  final String label, value;
  final VoidCallback onTap;
  final IconData icon;
  @override
  Widget build(BuildContext context) => ListTile(contentPadding: EdgeInsets.zero, leading: Icon(icon), title: Text(label), trailing: OutlinedButton(onPressed: onTap, child: Text(value)));
}

Future<String?> pickTime(BuildContext c, String cur) async {
  final m = minutesOf(cur);
  final t = await showTimePicker(
    context: c,
    initialTime: TimeOfDay(hour: m ~/ 60 % 24, minute: m % 60),
    builder: (c, w) => MediaQuery(data: MediaQuery.of(c).copyWith(alwaysUse24HourFormat: true), child: w!),
  );
  return t == null ? null : '${two(t.hour)}:${two(t.minute)}';
}

Future<DateTime?> pickDate(BuildContext c, DateTime cur) => showDatePicker(context: c, initialDate: cur, firstDate: DateTime(cur.year - 1), lastDate: DateTime(cur.year + 2));

/// Ô nhập số nguyên, tự lưu khi giá trị hợp lệ.
class NumField extends StatefulWidget {
  const NumField(this.label, this.value, this.onChanged, {super.key, this.min = 0, this.max = 100000, this.suffix, this.width = 150});
  final String label;
  final int value, min, max;
  final String? suffix;
  final double width;
  final void Function(int) onChanged;
  @override
  State<NumField> createState() => _NumFieldState();
}

class _NumFieldState extends State<NumField> {
  late final _c = TextEditingController(text: '${widget.value}');
  String? _err;
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    width: widget.width,
    child: TextField(
      controller: _c,
      keyboardType: TextInputType.number,
      decoration: InputDecoration(labelText: widget.label, suffixText: widget.suffix, errorText: _err),
      onChanged: (s) {
        final v = int.tryParse(s.trim());
        final ok = v != null && v >= widget.min && v <= widget.max;
        setState(() => _err = ok ? null : '${widget.min}–${widget.max}');
        if (ok) widget.onChanged(v);
      },
    ),
  );
}
