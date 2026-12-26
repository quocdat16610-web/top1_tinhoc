import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/app.dart';
import '../core/bank.dart';
import '../core/judge.dart';
import '../core/native.dart';
import '../core/sync.dart';
import '../core/time.dart';
import 'plan.dart';
import 'record.dart';
import 'widgets.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context), s = app.settings;
    Widget go(IconData i, String t, String sub, Widget w) => Card(
      child: ListTile(leading: Icon(i), title: Text(t), subtitle: Text(sub), trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => Scaffold(appBar: AppBar(title: Text(t)), body: w)))),
    );
    return Pane(
      children: [
        Text('Cài đặt', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 8),
        go(Icons.lock_clock, 'Khóa ứng dụng khi trễ hạn', '${app.focusOn ? 'Khóa: bật' : 'Khóa: tắt'} • ${app.playWatch ? 'Nhắc khi chơi: bật' : 'Nhắc khi chơi: tắt'} • ${app.blockedApps().length} ứng dụng trên máy này', const FocusSettings()),
        go(Icons.sync, 'Ghép nối điện thoại và máy tính', app.sync.status, const PairSettings()),
        go(Icons.library_books, 'Gói đề từ sách', app.bank.hasPack ? 'Đã nhập ${app.bank.packCount} bài' : 'Chưa nhập', const PackSettings()),
        if (app.canJudgeHere) go(Icons.terminal, 'Trình biên dịch C++', 'Kiểm tra g++ và hộp cát', const CompilerSettings()),
        go(Icons.videocam_outlined, 'Camera nhắc tập trung', app.camera.value.on ? 'Đã bật, chỉ chạy trong giờ học' : 'Đang tắt (mặc định)', const CameraSettings()),
        go(Icons.movie_creation_outlined, 'Quay video học', 'Quay màn hình, camera hoặc cả hai, tua nhanh tới x100', const RecordPage()),
        Section(
          'Thời gian học',
          children: [
            PickTile('Ngày bắt đầu', dayLabel(app.startDay), () async {
              final d = await pickDate(context, app.startDay);
              if (d != null) app.set({'start': dayKey(d)});
            }, icon: Icons.event),
            PickTile('Giờ dậy', '${s['wake']}', () async {
              final t = await pickTime(context, '${s['wake']}');
              if (t != null) app.set({'wake': t});
            }, icon: Icons.wb_sunny_outlined),
            PickTile('Giờ đi ngủ', '${s['sleep']}', () async {
              final t = await pickTime(context, '${s['sleep']}');
              if (t != null) app.set({'sleep': t});
            }, icon: Icons.bedtime_outlined),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              runSpacing: 14,
              children: [
                NumField('Số ngày', app.days, (v) => app.set({'days': v}), min: 1, max: 60),
                NumField('Rảnh mỗi ngày', s['free'] as int? ?? 240, (v) => app.set({'free': v}), max: 960, suffix: 'phút'),
                NumField('Học liền tối đa', s['breakEvery'] as int? ?? 45, (v) => app.set({'breakEvery': v}), min: 15, max: 180, suffix: 'phút'),
                NumField('Nghỉ ngắn', s['breakLen'] as int? ?? 8, (v) => app.set({'breakLen': v}), min: 3, max: 30, suffix: 'phút'),
                NumField('Đệm quanh lớp học', s['buffer'] as int? ?? 10, (v) => app.set({'buffer': v}), max: 60, suffix: 'phút', width: 170),
                NumField('Một bài thuật toán', s['lessonMin'] as int? ?? 25, (v) => app.set({'lessonMin': v}), min: 5, max: 120, suffix: 'phút', width: 170),
              ],
            ),
            const SizedBox(height: 12),
            const Text('Rảnh từng ngày (để trống theo mặc định):'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 14,
              children: [
                for (var i = 0; i < app.days; i++)
                  NumField(
                    dayLabel(addDays(app.startDay, i)),
                    app.freeMinutes(i),
                    (v) => app.set({
                      'freeBy': {...?(app.settings['freeBy'] as Map?)?.cast<String, dynamic>(), dayKey(addDays(app.startDay, i)): v},
                    }),
                    max: 960,
                    suffix: 'phút',
                    key: ValueKey('f$i${app.settings['start']}'),
                    width: 160,
                  ),
              ],
            ),
            Note('Đổi thời gian không tự đổi lịch đã xác nhận.', actions: [FilledButton.tonal(onPressed: () => showProposal(context), child: const Text('Xem lịch mới theo cài đặt này'))]),
          ],
        ),
        Section(
          'Dữ liệu',
          children: [
            const Text('Mọi dữ liệu nằm trên máy này. Ứng dụng không có máy chủ, không thu thập thông tin.'),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              OutlinedButton.icon(
                icon: const Icon(Icons.copy),
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: jsonEncode({'v': 1, 't': app.store.export()})));
                  if (context.mounted) toast(context, 'Đã chép bản sao lưu vào bộ nhớ tạm (không gồm khóa ghép nối${app.settings['syncSource'] == true ? '' : ', mã nguồn và ghi chú'}).');
                },
                label: const Text('Chép bản sao lưu'),
              ),
              OutlinedButton.icon(
                icon: const Icon(Icons.restore),
                onPressed: () async {
                  final t = (await Clipboard.getData('text/plain'))?.text ?? '';
                  if (!context.mounted) return;
                  try {
                    final n = app.store.merge((jsonDecode(t) as Map)['t'] as Map<String, dynamic>);
                    toast(context, 'Đã gộp $n bản ghi mới hơn từ bộ nhớ tạm.');
                  } catch (_) {
                    toast(context, 'Bộ nhớ tạm không chứa bản sao lưu hợp lệ.');
                  }
                },
                label: const Text('Gộp bản sao lưu từ bộ nhớ tạm'),
              ),
            ]),
          ],
        ),
      ],
    );
  }
}

class PackSettings extends StatefulWidget {
  const PackSettings({super.key});
  @override
  State<PackSettings> createState() => _PackSettingsState();
}

class _PackSettingsState extends State<PackSettings> {
  bool busy = false;
  String? msg;
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Pane(
      children: [
        const Text('Đề bài lấy từ cuốn sách PDF của bạn nên không đi kèm mã nguồn công khai. Chọn tệp GoiDe_200bai.zip đã được giao cùng ứng dụng để xem đề ngay trong máy. Gói chỉ chứa ảnh cắt từ trang sách và văn bản nhận dạng.'),
        Note(app.bank.hasPack ? 'Đã có đề của ${app.bank.packCount} bài.' : 'Chưa nhập gói đề.', tone: app.bank.hasPack ? Tone.ok : Tone.warn),
        FilledButton.icon(
          onPressed: busy
              ? null
              : () async {
                  final f = await openFile(acceptedTypeGroups: const [XTypeGroup(label: 'Gói đề', extensions: ['zip'], mimeTypes: ['application/zip', 'application/x-zip-compressed', 'application/octet-stream'])]);
                  if (f == null) return;
                  setState(() => busy = true);
                  try {
                    final n = await app.bank.importPack(Uint8List.fromList(await f.readAsBytes()));
                    msg = 'Đã nhập $n bài.';
                    app.setLocal({'pack': n});
                  } catch (e) {
                    msg = 'Không nhập được: ${e is FormatException ? e.message : e}';
                  }
                  if (mounted) setState(() => busy = false);
                },
          icon: const Icon(Icons.folder_zip),
          label: Text(busy ? 'Đang nhập…' : 'Chọn tệp gói đề (.zip)'),
        ),
        if (msg != null) Note(msg!),
      ],
    );
  }
}

class CompilerSettings extends StatefulWidget {
  const CompilerSettings({super.key});
  @override
  State<CompilerSettings> createState() => _CompilerSettingsState();
}

class _CompilerSettingsState extends State<CompilerSettings> {
  String? r;
  bool ok = false, busy = false;
  Future<void> _check() async {
    final app = AppScope.read(context);
    setState(() => busy = true);
    final v = await judge(app.sandbox, '#include <iostream>\nint main(){int a,b;std::cin>>a>>b;std::cout<<a+b;}', const [TestCase('2 3\n', '5\n')], (t, o) => o.trim() == '5');
    if (!mounted) return;
    setState(() {
      busy = false;
      ok = v.verdict.name == 'ac';
      r = ok ? 'Biên dịch và chạy thử trong hộp cát thành công (${v.maxMs} ms).' : '${verdictText[v.verdict]}: ${v.message}${v.firstFail?.stderr ?? ''}';
    });
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context), g = app.local['gpp'] as String? ?? '';
    return Pane(
      children: [
        const Text('Ứng dụng dùng g++ (MinGW-w64) có sẵn trên máy để biên dịch. Cài một lần bằng lệnh sau trong PowerShell, rồi mở lại ứng dụng:'),
        const CodeBox('winget install -e --id BrechtSanders.WinLibs.POSIX.UCRT'),
        const Text('Nếu đã có Code::Blocks hoặc Dev-C++, bạn có thể chọn thẳng tệp g++.exe trong thư mục của chúng.'),
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(g.isEmpty ? 'Tự tìm g++ trong PATH' : g),
          trailing: Wrap(children: [
            TextButton(
              onPressed: () async {
                final f = await openFile(acceptedTypeGroups: const [XTypeGroup(label: 'g++.exe', extensions: ['exe'])]);
                if (f != null) app.setLocal({'gpp': f.path});
              },
              child: const Text('Chọn g++.exe'),
            ),
            if (g.isNotEmpty) TextButton(onPressed: () => app.setLocal({'gpp': ''}), child: const Text('Bỏ chọn')),
          ]),
        ),
        FilledButton(onPressed: busy ? null : _check, child: Text(busy ? 'Đang thử…' : 'Chạy thử')),
        if (r != null) Note(r!, tone: ok ? Tone.ok : Tone.bad),
        const Section('Cách ly', children: [
          Text('Trên Windows, chương trình của bạn chạy trong AppContainer: không có mạng, không đọc được tệp cá nhân, không tạo tiến trình con, bị giới hạn thời gian và bộ nhớ. Nếu không tạo được môi trường này, ứng dụng từ chối chạy thay vì chạy với quyền đầy đủ.'),
        ]),
      ],
    );
  }
}

class CameraSettings extends StatelessWidget {
  const CameraSettings({super.key});
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return ValueListenableBuilder(
      valueListenable: app.camera,
      builder: (c, v, _) => Pane(
        children: [
          const Text('Camera chỉ kiểm tra có khuôn mặt hướng về máy hay không. Hình được xử lý trong bộ nhớ của máy này rồi bỏ ngay: không lưu, không gửi, không nhận ra bạn là ai, không đoán cảm xúc.'),
          const Note('Kết quả không chắc chắn: cúi xuống viết, ngồi nghiêng hay thiếu sáng đều có thể bị tính là "không thấy mặt". Vì vậy camera chỉ nhắc nhẹ, không bao giờ khóa ứng dụng hay trừ tiến độ.'),
          SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Nhắc tập trung bằng camera'), subtitle: const Text('Camera tự mở khi tới giờ học C++ hoặc giải thuật, tự tắt khi xong bài, giờ guitar, giờ nghỉ và ngoài lịch. Đầu màn hình luôn có thanh báo và nút tắt.'), value: v.on, onChanged: app.native.hasCamera ? (x) => x ? app.cameraOn() : app.cameraOff() : null),
          const Text('Gõ phím, bấm hay cuộn trong ứng dụng được tính là đang học. Mỗi lần vắng mặt chỉ nhắc một lần.'),
          SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Hiện nút bật nhanh ở trang Hôm nay'), value: app.local['camAsk'] == true, onChanged: (x) => app.setLocal({'camAsk': x})),
          const SizedBox(height: 8),
          NumField('Nhắc sau', app.local['camRemind'] as int? ?? 120, (x) => app.setLocal({'camRemind': x}), min: 30, max: 1800, suffix: 'giây'),
        ],
      ),
    );
  }
}

class PairSettings extends StatefulWidget {
  const PairSettings({super.key, this.fromSetup = false});

  /// Mở từ màn hình thiết lập: tự đóng khi đã lấy được lịch.
  final bool fromSetup;
  @override
  State<PairSettings> createState() => _PairSettingsState();
}

class _PairSettingsState extends State<PairSettings> {
  final code = TextEditingController(), addr = TextEditingController();
  bool busy = false;
  List<String> ips = const [];
  @override
  void initState() {
    super.initState();
    SyncService.addresses().then((v) => mounted ? setState(() => ips = v) : null, onError: (_) {});
  }

  @override
  void dispose() {
    code.dispose();
    addr.dispose();
    super.dispose();
  }

  Future<void> _pair(String c, {String? a}) async {
    setState(() => busy = true);
    await AppScope.read(context).sync.pair(c, address: a);
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context), sy = app.sync, host = sy.isHost;
    if (widget.fromSetup && app.ready && !sy.held) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) Navigator.popUntil(context, (r) => r.isFirst);
      });
    }
    final my = app.store.get('local', 'pair')?['code'] as String?;
    return Pane(
      children: [
        Note(sy.status, tone: sy.connected ? Tone.ok : Tone.info),
        ScheduleChoice(app),
        if (sy.connected && sy.skew.inSeconds.abs() > 60) Note('Đồng hồ hai máy lệch ${sy.skew.inSeconds.abs()} giây. Hãy bật chỉnh giờ tự động để khóa/mở đúng lúc.', tone: Tone.warn),
        const Text('Hai máy nối trực tiếp trong cùng mạng Wi-Fi (hoặc điện thoại phát Wi-Fi cho máy tính), dữ liệu được mã hóa AES-256 bằng khóa sinh từ mã ghép nối. Khi không cùng mạng, mỗi máy vẫn khóa/mở theo lịch đã đồng bộ lần cuối.'),
        const SizedBox(height: 12),
        if (host) ...[
          if (my == null)
            FilledButton(onPressed: busy ? null : () => _pair(newPairCode()), child: Text(busy ? 'Đang tạo khóa…' : 'Tạo mã ghép nối'))
          else ...[
            const Text('Nhập mã này trên điện thoại:'),
            SelectableText(my, style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontFamily: 'Consolas')),
            Text('Địa chỉ máy tính: ${ips.isEmpty ? 'chưa có mạng' : ips.join(', ')}'),
            const Text('Windows có thể hỏi quyền tường lửa: chọn "Mạng riêng tư" (Private).'),
          ],
        ] else if (!sy.paired) ...[
          TextField(controller: code, textCapitalization: TextCapitalization.characters, autocorrect: false, decoration: const InputDecoration(labelText: 'Mã ghép nối hiện trên máy tính'), onChanged: (_) => setState(() {})),
          const SizedBox(height: 12),
          TextField(controller: addr, keyboardType: TextInputType.url, decoration: const InputDecoration(labelText: 'Địa chỉ máy tính (để trống nếu muốn tự tìm)', hintText: '192.168.1.5')),
          const SizedBox(height: 12),
          FilledButton(onPressed: busy || !validCode(code.text) ? null : () => _pair(code.text, a: addr.text.trim()), child: Text(busy ? 'Đang ghép nối…' : 'Ghép nối')),
        ],
        if (sy.paired)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () async {
                  if (await confirm(context, 'Hủy ghép nối?', 'Khóa trên máy này bị xóa. Muốn nối lại phải tạo mã mới.')) await sy.unpair();
                },
                child: const Text('Hủy ghép nối'),
              ),
            ),
          ),
        Section(
          'Dữ liệu được đồng bộ',
          children: [
            const Text('Luôn đồng bộ: lịch, lớp học thêm, tiến độ, kết quả quiz và guitar, chỉnh sửa đề, danh sách ứng dụng bị khóa, trạng thái khóa và "đang có cuộc gọi" (không có số điện thoại hay tên người gọi).'),
            SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Đồng bộ cả mã nguồn C++ và ghi chú'), value: app.settings['syncSource'] == true, onChanged: (v) {
              app.set({'syncSource': v});
              if (v) sy.resync();
            }),
            if (app.canJudgeHere)
              SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Chấm bài giúp điện thoại đã ghép nối'), subtitle: const Text('Máy này sẽ nhận mã C++ từ điện thoại và chạy trong hộp cát'), value: app.local['serveJudge'] == true, onChanged: (v) => app.setLocal({'serveJudge': v}))
            else
              SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Cho phép gửi mã sang máy tính để chấm'), subtitle: const Text('Tắt để ứng dụng hỏi lại trước lần gửi kế tiếp'), value: app.local['judgeConsent'] == true, onChanged: (v) => app.setLocal({'judgeConsent': v})),
          ],
        ),
      ],
    );
  }
}

/// Hỏi giữ lịch nào khi cả hai máy đều đã có lịch. Không tự đổi lịch đã xác nhận.
class ScheduleChoice extends StatelessWidget {
  const ScheduleChoice(this.app, {super.key});
  final App app;

  static String _sum(Map d) {
    int n(String t) => (d[t] as Map? ?? const {}).length;
    final jobs = (d['block'] as Map? ?? const {}).values.where((b) => (b as Map)['kind'] != 'break').length;
    final s = ((d['settings'] as Map?)?['main'] as Map?)?['start'];
    return 'bắt đầu ${s is String ? dayLabel(parseDay(s)) : '?'}, $jobs việc, ${n('class')} lớp học thêm, ${n('off')} giờ bận';
  }

  @override
  Widget build(BuildContext context) {
    final o = app.sync.otherSchedule;
    if (o == null) return const SizedBox.shrink();
    return Note(
      'Cả hai máy đều đã có lịch. Bạn muốn dùng lịch nào cho cả hai?\n'
      '• Máy tính: ${_sum(o)}\n• Điện thoại này: ${_sum(app.store.exportSchedule())}\n'
      'Lịch không chọn sẽ bị thay ở máy đó. Tiến độ bài đã làm được giữ từ cả hai máy.',
      tone: Tone.warn,
      actions: [
        FilledButton(onPressed: () => app.sync.chooseSchedule(theirs: true), child: const Text('Dùng lịch máy tính')),
        OutlinedButton(onPressed: () => app.sync.chooseSchedule(theirs: false), child: const Text('Dùng lịch điện thoại')),
      ],
    );
  }
}

class FocusSettings extends StatefulWidget {
  const FocusSettings({super.key});
  @override
  State<FocusSettings> createState() => _FocusSettingsState();
}

class _FocusSettingsState extends State<FocusSettings> with WidgetsBindingObserver {
  List<AppInfo>? apps;
  Map perm = const {};
  String q = '';
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) _load();
  }

  Future<void> _load() async {
    final n = AppScope.read(context).native;
    try {
      final p = await n.permissions(), a = await n.apps();
      if (mounted) {
        setState(() {
          perm = p;
          apps = a..sort((x, y) => x.name.toLowerCase().compareTo(y.name.toLowerCase()));
        });
      }
    } catch (e) {
      if (mounted) toast(context, 'Không đọc được danh sách ứng dụng: $e');
    }
  }

  static const _perm = {
    'usage': ('Xem ứng dụng đang mở', 'Để biết khi nào bạn mở một ứng dụng đã chọn khóa.', true),
    'overlay': ('Hiển thị trên ứng dụng khác', 'Để phủ màn hình nhắc nhở lên ứng dụng bị khóa.', true),
    'notify': ('Thông báo', 'Để luôn hiện thông báo khi chế độ khóa đang canh giờ.', true),
    'phone': ('Trạng thái cuộc gọi', 'Để tự mở khóa khi có cuộc gọi đến. Ứng dụng không đọc số điện thoại.', true),
    'calls': ('Thông báo cuộc gọi Zalo, Messenger… (tùy chọn)', 'Chỉ xem loại thông báo có phải "cuộc gọi" hay không, không đọc nội dung.', false),
    'battery': ('Không bị tắt để tiết kiệm pin (tùy chọn)', 'Một số máy tắt ứng dụng chạy nền làm khóa không hoạt động.', false),
  };

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context), s = app.settings, os = Platform.operatingSystem, sel = app.blockedApps().toSet();
    final missing = [for (final e in _perm.entries) if (e.value.$3 && perm[e.key] == false) e.key];
    final l = (apps ?? const <AppInfo>[]).where((a) => q.isEmpty || a.name.toLowerCase().contains(q) || a.id.toLowerCase().contains(q)).toList()..sort((a, b) => (sel.contains(b.id) ? 1 : 0) - (sel.contains(a.id) ? 1 : 0));
    return Pane(
      children: [
        SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Tự khóa khi quá hạn mà việc chưa xong'), subtitle: const Text('Áp dụng cho cả hai máy đã ghép nối'), value: app.focusOn, onChanged: (v) => app.set({'focus': v})),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Nhắc khi tôi đang chơi trong giờ học'),
          subtitle: const Text('Trong giờ C++ hoặc giải thuật, mở ứng dụng đã chọn bên dưới quá 1 phút thì hiện thông báo một lần. Chỉ nhắc, không khóa. Chỉ xét ứng dụng đã chọn, không xem nội dung, không gửi sang máy khác.'),
          value: app.playWatch,
          onChanged: (v) => app.setLocal({'playWatch': v}),
        ),
        Wrap(spacing: 10, runSpacing: 14, children: [
          NumField('Cho trễ thêm', s['grace'] as int? ?? 10, (v) => app.set({'grace': v}), max: 180, suffix: 'phút'),
          NumField('Khóa tối đa', s['maxLock'] as int? ?? 3, (v) => app.set({'maxLock': v}), min: 1, max: 12, suffix: 'giờ'),
        ]),
        const Note(
          'Khóa tự mở khi: xong việc, có cuộc gọi đến (tạm mở cả hai máy, hết cuộc gọi khóa lại), tới giờ ngủ, hết thời gian tối đa, hoặc bạn bấm Thoát khẩn cấp. '
          'Màn hình cuộc gọi, trình gọi điện, cuộc gọi khẩn cấp, Cài đặt, trợ năng, bàn phím và ứng dụng hệ thống không bao giờ bị khóa.',
        ),
        if (Platform.isWindows)
          const Note('Trên Windows, ứng dụng bị khóa sẽ được thu nhỏ mỗi khi bạn mở nó, không bị tắt nên không mất dữ liệu. Windows không cho biết cuộc gọi đến của Zalo, Teams…, nên máy tính chỉ tạm mở khóa theo cuộc gọi trên điện thoại đã ghép nối. Trình duyệt bị khóa là khóa mọi trang web.', tone: Tone.warn),
        if (!Native.supported) const Note('Máy này không hỗ trợ khóa ứng dụng.', tone: Tone.warn),
        if (missing.isNotEmpty) Note('Còn thiếu quyền nên CHƯA khóa hoặc nhắc được trên máy này: ${missing.map((k) => _perm[k]!.$1).join(', ')}.', tone: Tone.bad),
        if (perm.isNotEmpty)
          Section('Quyền cần cấp một lần', children: [
            for (final e in _perm.entries)
              if (perm.containsKey(e.key))
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(perm[e.key] == true ? Icons.check_circle : Icons.circle_outlined, color: perm[e.key] == true ? Theme.of(context).colorScheme.primary : null),
                  title: Text(e.value.$1),
                  subtitle: Text(e.value.$2),
                  trailing: perm[e.key] == true ? null : FilledButton.tonal(onPressed: () => app.native.call<void>('requestPermission', {'which': e.key}).then((_) => _load(), onError: (Object x) => mounted ? toast(this.context, '$x') : null), child: const Text('Cấp')),
                ),
          ]),
        Section(
          'Ứng dụng bị khóa trên máy này (${sel.length})',
          children: [
            TextField(decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Tìm ứng dụng'), onChanged: (v) => setState(() => q = v.trim().toLowerCase())),
            if (Platform.isWindows)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text('Danh sách gồm các chương trình đang mở. Hãy mở ứng dụng muốn khóa rồi quay lại đây.', style: Theme.of(context).textTheme.bodySmall),
              ),
            if (apps == null && Native.supported) const Padding(padding: EdgeInsets.all(12), child: LinearProgressIndicator()),
            for (final a in [for (final id in sel) if (!(apps ?? const []).any((x) => x.id == id)) AppInfo(id, id, false), ...l])
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: sel.contains(a.id),
                title: Text(a.name),
                subtitle: Text(a.calls ? '${a.id}\nCó gọi thoại: khóa có thể làm bạn khó nhận cuộc gọi trong ứng dụng này' : a.id),
                isThreeLine: a.calls,
                onChanged: (v) => app.store.put('focus', os, {'apps': [...sel.where((x) => x != a.id), if (v!) a.id]}),
              ),
          ],
        ),
      ],
    );
  }
}
