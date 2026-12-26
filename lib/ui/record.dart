import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../core/app.dart';
import '../core/time.dart';
import 'widgets.dart';

const recordKinds = {
  'cam_front': (Icons.camera_front, 'Camera trước'),
  'cam_back': (Icons.camera_rear, 'Camera sau'),
  'cam': (Icons.videocam, 'Camera'),
  'screen': (Icons.screen_share_outlined, 'Màn hình'),
  'both': (Icons.picture_in_picture_alt, 'Màn hình + camera'),
};
const recordSpeeds = [1, 10, 30, 100];

String clock(Duration d) => '${d.inHours > 0 ? '${d.inHours}:' : ''}${two(d.inMinutes % 60)}:${two(d.inSeconds % 60)}';
String speedName(int s) => s == 1 ? 'Bình thường' : 'Tua nhanh x$s';

/// Thanh luôn hiện khi đang quay, ở mọi trang.
class RecordBar extends StatelessWidget {
  const RecordBar(this.app, {super.key});
  final App app;
  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: app.record,
    builder: (c, v, _) {
      if (!v.busy) return const SizedBox.shrink();
      final k = Theme.of(c).colorScheme;
      return Material(
        color: k.errorContainer,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
          child: Wrap(
            spacing: 10,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Icon(Icons.fiber_manual_record, color: k.error, size: 18),
              if (v.since == null) const Text('Đang chuẩn bị quay…') else _Elapsed(app, v),
              FilledButton(onPressed: v.stopping ? null : app.recordStop, child: Text(v.stopping ? 'Đang lưu…' : 'Dừng quay')),
            ],
          ),
        ),
      );
    },
  );
}

class _Elapsed extends StatefulWidget {
  const _Elapsed(this.app, this.v);
  final App app;
  final RecordView v;
  @override
  State<_Elapsed> createState() => _ElapsedState();
}

class _ElapsedState extends State<_Elapsed> {
  late final Timer t = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  @override
  void initState() {
    super.initState();
    t;
  }

  @override
  void dispose() {
    t.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final v = widget.v, d = widget.app.now.difference(v.since!);
    return Text('Đang quay ${recordKinds[v.kind]!.$2.toLowerCase()} ${clock(d)}${v.speed > 1 ? ' • video x${v.speed} dài ${clock(d ~/ v.speed)}' : ''}');
  }
}

class RecordPage extends StatefulWidget {
  const RecordPage({super.key});
  @override
  State<RecordPage> createState() => _RecordPageState();
}

class _RecordPageState extends State<RecordPage> {
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final kinds = Platform.isAndroid ? const ['cam_front', 'cam_back', 'screen', 'both'] : const ['cam', 'screen', 'both'];
    final saved = app.local['recKind'], kind = kinds.contains(saved) ? saved as String : kinds.first;
    final speed = app.local['recSpeed'] as int? ?? 100;
    return Column(
      children: [
        RecordBar(app),
        Expanded(
          child: ValueListenableBuilder(
            valueListenable: app.record,
            builder: (c, v, _) => Pane(
              children: [
                Text('Quay gì', style: Theme.of(c).textTheme.titleMedium),
                const SizedBox(height: 8),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final k in kinds)
                    ChoiceChip(
                      avatar: Icon(recordKinds[k]!.$1, size: 18),
                      showCheckmark: false,
                      label: Text(recordKinds[k]!.$2),
                      selected: k == kind,
                      onSelected: v.busy ? null : (_) => app.setLocal({'recKind': k}),
                    ),
                ]),
                const SizedBox(height: 16),
                Text('Tốc độ video', style: Theme.of(c).textTheme.titleMedium),
                const SizedBox(height: 8),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final s in recordSpeeds) ChoiceChip(label: Text(speedName(s)), selected: s == speed, onSelected: v.busy ? null : (_) => app.setLocal({'recSpeed': s})),
                ]),
                const SizedBox(height: 8),
                Text(speed == 1 ? 'Học 1 giờ thì video dài 1 giờ, tệp có thể nặng 2 đến 3 GB.' : 'Học 1 giờ thì video dài ${clock(Duration(seconds: 3600 ~/ speed))}.'),
                const SizedBox(height: 12),
                if (!v.busy)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: FilledButton.icon(onPressed: app.native.hasCamera ? () => app.recordStart(kind, speed) : null, icon: const Icon(Icons.fiber_manual_record), label: const Text('Bắt đầu quay')),
                  ),
                if (!app.native.hasCamera) const Note('Máy này không hỗ trợ quay video.', tone: Tone.warn),
                if (v.busy && v.kind != 'screen') _Preview(app),
                if (kind == 'both') Text('Quay màn hình, ${Platform.isAndroid ? 'camera trước' : 'camera'} nằm ở ô nhỏ góc dưới bên phải của video.'),
                if (kind == 'screen' || kind == 'both')
                  Note(
                    'Video màn hình thu lại mọi thứ đang hiện: tin nhắn, thông báo, mật khẩu. Hãy tắt những gì không muốn quay.${Platform.isAndroid ? '' : ' Chỉ quay màn hình chính.'}',
                    tone: Tone.warn,
                  ),
                if (kind != 'screen' && app.camera.value.on)
                  const Note('Khi quay camera, phần nhắc tập trung bằng camera tạm dừng và tự chạy lại sau đó.'),
                Note(
                  'Chỉ quay khi bạn bấm nút, không thu tiếng. Video lưu trên máy này trong ${Platform.isAndroid ? 'Movies/HocTap13Ngay (xem được trong Thư viện ảnh)' : 'thư mục Video\\HocTap13Ngay'}, không gửi đi đâu và không đồng bộ. '
                  'Hãy bấm Dừng quay trước khi tắt máy, nếu không video có thể hỏng.',
                ),
                Section('Video đã quay', children: [
                  if (app.recordings.isEmpty) const Text('Chưa có video nào.'),
                  for (final r in app.recordings)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(recordKinds[r['kind']]?.$1 ?? Icons.movie),
                      title: Text('${dayLabel(DateTime.fromMillisecondsSinceEpoch(r['at'] as int))} ${hm(DateTime.fromMillisecondsSinceEpoch(r['at'] as int))}'),
                      subtitle: Text('${speedName(r['speed'] as int)} • quay trong ${clock(Duration(seconds: r['secs'] as int))}'),
                      trailing: TextButton(onPressed: () => app.openVideo('${r['path']}'), child: const Text('Mở')),
                    ),
                ]),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Preview extends StatefulWidget {
  const _Preview(this.app);
  final App app;
  @override
  State<_Preview> createState() => _PreviewState();
}

class _PreviewState extends State<_Preview> {
  ui.Image? img;
  @override
  void initState() {
    super.initState();
    widget.app.preview.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    widget.app.preview.removeListener(_load);
    img?.dispose();
    super.dispose();
  }

  void _load() {
    final p = widget.app.preview.value;
    if (p == null) return;
    ui.decodeImageFromPixels(p.rgba, p.w, p.h, ui.PixelFormat.rgba8888, (i) {
      if (!mounted) return i.dispose();
      setState(() {
        img?.dispose();
        img = i;
      });
    });
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Xem trước để căn góc máy (cập nhật chậm):'),
        const SizedBox(height: 6),
        SizedBox(height: 220, child: img == null ? const Center(child: Text('Đang chờ hình…')) : RawImage(image: img, fit: BoxFit.contain)),
      ],
    ),
  );
}
