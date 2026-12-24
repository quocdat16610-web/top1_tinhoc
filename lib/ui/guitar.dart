import 'dart:async';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:record/record.dart';

import '../core/app.dart';
import '../core/chords.dart';
import '../core/store.dart';
import '../core/time.dart';
import 'widgets.dart';

const _sets = {
  'Em – G (dễ nhất)': 'Em G', 'C – G – Am – F': 'C G Am F', 'G – D – Em – C': 'G D Em C',
  'Am – Dm – E': 'Am Dm E', 'A – D – E': 'A D E', 'Tự nhập': '', //
};

class GuitarPage extends StatefulWidget {
  const GuitarPage({super.key, this.standalone = false});
  final bool standalone;
  @override
  State<GuitarPage> createState() => _GuitarPageState();
}

class _GuitarPageState extends State<GuitarPage> {
  String set = _sets.keys.first;
  final custom = TextEditingController(text: 'C G Am F');
  late final rec = AudioRecorder();
  bool recUsed = false;
  StreamSubscription<Uint8List>? sub;
  Timer? timer;
  bool running = false, mic = false;
  int sec = 0, samples = 0;
  ChordTracker? tr;
  ChordDetector? det;
  ChordGuess guess = const ChordGuess('', 0, 0);
  String? err;
  static const rate = 44100;
  final carry = BytesBuilder();

  List<String> get chords => (set == 'Tự nhập' ? custom.text : _sets[set]!).trim().split(RegExp(r'[\s,\-–]+')).where((x) => RegExp(r'^[A-G]#?m?7?$').hasMatch(x)).toList();

  @override
  void dispose() {
    timer?.cancel();
    sub?.cancel();
    if (recUsed) rec.dispose();
    custom.dispose();
    super.dispose();
  }

  Future<void> _start(bool useMic) async {
    if (chords.isEmpty) return setState(() => err = 'Chưa có hợp âm hợp lệ. Ví dụ: C G Am F (dùng dấu # thay cho giáng).');
    setState(() {
      err = null;
      tr = ChordTracker(chords);
      det = ChordDetector(rate);
      samples = 0;
      mic = false;
      running = true;
    });
    timer?.cancel();
    timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(() => sec++));
    if (!useMic) return;
    try {
      recUsed = true;
      if (!await rec.hasPermission()) {
        return setState(() => err = 'Chưa có quyền micro. Buổi tập vẫn tính giờ; bạn có thể đánh dấu thủ công.');
      }
      final s = await rec.startStream(const RecordConfig(encoder: AudioEncoder.pcm16bits, sampleRate: rate, numChannels: 1));
      if (!mounted) return;
      sub = s.listen(_pcm, onError: (Object e) => _micFail('$e'));
      setState(() => mic = true);
    } catch (e) {
      _micFail('$e');
    }
  }

  void _micFail(String e) {
    if (mounted) {
      setState(() {
        mic = false;
        err = 'Không dùng được micro ($e). Buổi tập vẫn tính giờ; hãy đánh dấu thủ công.';
      });
    }
  }

  void _pcm(Uint8List d) {
    // Ghép phần lẻ để luôn đọc đúng mẫu 16-bit; âm thanh chỉ nằm trong bộ nhớ rồi bỏ.
    carry.add(d);
    final all = carry.takeBytes(), n = all.length ~/ 2;
    if (all.length.isOdd) carry.addByte(all.last);
    final v = ByteData.sublistView(all), pcm = Int16List(n);
    for (var i = 0; i < n; i++) {
      pcm[i] = v.getInt16(i * 2, Endian.little);
    }
    samples += n;
    final g = det!.add(pcm);
    if (g.isEmpty || !mounted) return;
    for (final x in g) {
      tr!.feed(x, samples * 1000 ~/ rate);
    }
    setState(() => guess = g.last);
  }

  Future<void> _stop({bool save = true}) async {
    timer?.cancel();
    await sub?.cancel();
    sub = null;
    try {
      if (recUsed) await rec.stop();
    } catch (_) {}
    if (!mounted) return;
    final app = AppScope.read(context), t = tr;
    if (save && sec >= 10) {
      app.store.put('guitar', newId(), {'date': dayKey(app.studyDay(app.now)), 'sec': sec, 'set': chords.join(' '), 'mic': mic, 'ok': t?.correct ?? 0, 'n': t?.events.length ?? 0, 'avg': t?.avgChange});
      toast(context, 'Đã lưu ${sec ~/ 60} phút ${sec % 60} giây.');
    }
    setState(() {
      running = false;
      mic = false;
      sec = 0;
      guess = const ChordGuess('', 0, 0);
    });
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context), t = Theme.of(context).textTheme, today = app.guitarMinutes(app.studyDay(app.now));
    final hist = app.store.all('guitar').map((e) => e.value).toList()..sort((a, b) => (b['u'] as int) - (a['u'] as int));
    return Pane(
      children: [
        Row(children: [if (widget.standalone) const BackButton(), Text('Guitar 15 phút', style: t.headlineSmall)]),
        const SizedBox(height: 8),
        LinearProgressIndicator(value: ((today * 60 + sec) / 900).clamp(0, 1), minHeight: 10, borderRadius: BorderRadius.circular(5)),
        const SizedBox(height: 4),
        Text('Hôm nay $today/15 phút${running ? ' • đang tập ${two(sec ~/ 60)}:${two(sec % 60)}' : ''}'),
        if (err != null) Note(err!, tone: Tone.warn),
        if (!running) ...[
          Section('Chọn bài tập', children: [
            Wrap(spacing: 8, runSpacing: 8, children: [for (final k in _sets.keys) ChoiceChip(label: Text(k), selected: set == k, onSelected: (_) => setState(() => set = k))]),
            if (set == 'Tự nhập') Padding(padding: const EdgeInsets.only(top: 12), child: TextField(controller: custom, decoration: const InputDecoration(labelText: 'Dãy hợp âm (trưởng, thứ, 7)', hintText: 'C G Am F'))),
          ]),
          const Note('Micro được phân tích ngay trên máy và không ghi lại thành tệp. Nhận dạng chỉ là ước lượng: tiếng ồn, dây lệch, hợp âm lạ hoặc quạt chép đều làm sai. Bạn luôn có thể sửa kết quả hoặc tập không cần micro.'),
          Wrap(spacing: 8, runSpacing: 8, children: [
            FilledButton.icon(onPressed: () => _start(true), icon: const Icon(Icons.mic), label: const Text('Tập có micro')),
            OutlinedButton.icon(onPressed: () => _start(false), icon: const Icon(Icons.timer_outlined), label: const Text('Tập không cần micro')),
            TextButton(
              onPressed: () async {
                if (await confirm(context, 'Đánh dấu đã tập?', 'Ghi nhận 15 phút guitar hôm nay do bạn tự khai.')) {
                  app.store.put('guitar', newId(), {'date': dayKey(app.studyDay(app.now)), 'sec': 900, 'set': 'tự đánh dấu', 'mic': false, 'ok': 0, 'n': 0});
                }
              },
              child: const Text('Đánh dấu đã tập 15 phút'),
            ),
          ]),
        ] else
          ..._session(t),
        Section('Các buổi gần đây', children: [
          if (hist.isEmpty) const Text('Chưa có buổi tập nào.'),
          for (final h in hist.take(10))
            ListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              title: Text('${h['set']}'),
              subtitle: Text('${dayLabel(parseDay(h['date'] as String))} • ${(h['sec'] as int) ~/ 60} phút${(h['n'] as int? ?? 0) > 0 ? ' • đúng ${h['ok']}/${h['n']}' : ''}${h['avg'] != null ? ' • chuyển trung bình ${((h['avg'] as int) / 1000).toStringAsFixed(1)} giây' : ''}'),
            ),
        ]),
      ],
    );
  }

  List<Widget> _session(TextTheme t) {
    final x = tr!, n = x.events.length;
    return [
      Section(
        'Hợp âm cần đánh',
        children: [
          Center(child: Text(x.next, style: t.displayLarge)),
          if (mic) ...[
            Center(child: Text(guess.name.isEmpty ? (guess.level < 0.006 ? 'Chưa nghe thấy đàn' : 'Chưa rõ hợp âm') : 'Nghe giống ${guess.name} • độ tin cậy ${(guess.confidence * 100).round()}%', style: t.titleMedium)),
            const SizedBox(height: 8),
            LinearProgressIndicator(value: guess.confidence),
            const SizedBox(height: 8),
            Text('Đúng ${x.correct}/$n lần nhận được${x.avgChange == null ? '' : ' • chuyển hợp âm trung bình ${(x.avgChange! / 1000).toStringAsFixed(1)} giây'}'),
          ],
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            OutlinedButton(onPressed: () => setState(() {
              x.events.add(ChordEvent(x.next, 1, null, x.next)..manual = true);
              x.skip();
            }), child: const Text('Tôi đánh đúng, sang hợp âm kế')),
            FilledButton(onPressed: _stop, child: const Text('Kết thúc và lưu')),
            TextButton(onPressed: () => _stop(save: false), child: const Text('Bỏ buổi này')),
          ]),
        ],
      ),
      if (n > 0)
        Section('Sửa nếu máy nhận sai', children: [
          for (final e in x.events.reversed.take(8))
            ListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              title: Text('Cần ${e.target} • nghe ${e.name} (${(e.confidence * 100).round()}%)${e.changeMs == null ? '' : ' • ${(e.changeMs! / 1000).toStringAsFixed(1)} giây'}'),
              trailing: SegmentedButton<bool>(
                segments: const [ButtonSegment(value: true, icon: Icon(Icons.check)), ButtonSegment(value: false, icon: Icon(Icons.close))],
                showSelectedIcon: false,
                selected: {e.correct},
                onSelectionChanged: (s) => setState(() => e.manual = s.first),
              ),
            ),
        ]),
    ];
  }
}
