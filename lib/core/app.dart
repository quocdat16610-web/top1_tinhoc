import 'dart:async';
import 'dart:io';
import 'dart:math' show max;

import 'package:flutter/services.dart' show Uint8List;
import 'package:flutter/widgets.dart';

import 'bank.dart';
import 'focus.dart';
import 'judge.dart';
import 'lessons.dart';
import 'native.dart';
import 'planner.dart';
import 'store.dart';
import 'sync.dart';
import 'time.dart';

enum BlockState { todo, doing, done, missed }

/// Trạng thái chung và các thao tác nghiệp vụ của ứng dụng.
class App extends ChangeNotifier {
  App({required this.store, required this.bank, SyncService? sync, Native? native, Sandbox? sandbox, DateTime Function()? clock})
    : native = native ?? Native(),
      clock = clock ?? DateTime.now {
    this.sync = sync ?? SyncService(store, isHost: !Platform.isAndroid);
    this.sandbox = sandbox ?? (Platform.isWindows ? WindowsSandbox(() => local['gpp'] as String? ?? '') : (Platform.isLinux ? LinuxSandbox() : NoSandbox()));
    store.addListener(_onStore);
    this.sync.addListener(notifyListeners);
  }

  final Store store;
  final Bank bank;
  final Native native;
  final DateTime Function() clock;
  late final SyncService sync;
  late final Sandbox sandbox;
  final calls = CallGate();
  Timer? _tick;
  final _subs = <StreamSubscription<Object?>>[];
  final _waiting = <String, (Completer<JudgeResult>, void Function(int, int)?)>{};

  /// Thông báo ngắn để giao diện hiển thị.
  final notice = ValueNotifier<String?>(null);
  final camera = ValueNotifier<CameraView>(const CameraView(false, '', 0));

  DateTime get now => clock();
  Rec get settings => store.get('settings', 'main') ?? const {};
  Rec get local => store.get('local', 'main') ?? const {};
  void set(Rec v) => store.patch('settings', 'main', v);
  void setLocal(Rec v) => store.patch('local', 'main', v);

  Future<void> init() async {
    _subs.add(native.events.listen(_onNative));
    _subs.add(sync.messages.listen(_onMessage));
    await sync.start();
    _tick = Timer.periodic(const Duration(seconds: 5), (_) {
      _pushFocus();
      cameraSync();
      playSync();
    });
    _pushFocus();
  }

  @override
  void dispose() {
    _tick?.cancel();
    for (final s in _subs) {
      s.cancel();
    }
    sync.removeListener(notifyListeners);
    sync.stop();
    store.removeListener(_onStore);
    store.flush();
    super.dispose();
  }

  void _onStore() {
    _cache = null;
    _pushFocus();
    cameraSync();
    notifyListeners();
  }

  // ---------------------------------------------------------------- Thiết lập và lịch

  bool get ready => settings['start'] is String;
  DateTime get startDay => parseDay(settings['start'] as String);
  int get days => settings['days'] as int? ?? 13;
  List<MapEntry<String, Rec>> get busyRecords => [...store.all('class'), ...store.all('off')]..sort((a, b) => '${a.value['date']}${a.value['from']}'.compareTo('${b.value['date']}${b.value['from']}'));

  static Span spanOf(Rec r) {
    final d = parseDay(r['date'] as String), a = minutesOf(r['from'] as String), b = minutesOf(r['to'] as String);
    return Span(at(d, a), at(d, b <= a ? b + 1440 : b), r['name'] as String? ?? 'Bận');
  }

  int freeMinutes(int i) {
    final m = settings['freeBy'] as Map? ?? const {};
    return m[dayKey(addDays(startDay, i))] as int? ?? settings['free'] as int? ?? 240;
  }

  PlanInput get input => PlanInput(
    startDay: startDay,
    days: days,
    wake: minutesOf(settings['wake'] as String? ?? '06:00'),
    sleep: minutesOf(settings['sleep'] as String? ?? '23:00'),
    freeMinutes: freeMinutes,
    busy: [for (final e in busyRecords) spanOf(e.value)],
    breakEvery: settings['breakEvery'] as int? ?? 45,
    breakLen: settings['breakLen'] as int? ?? 8,
    buffer: settings['buffer'] as int? ?? 10,
  );

  List<Block>? _cache;
  List<Block> get blocks => _cache ??= [for (final e in store.all('block')) Block.from(e.key, e.value)]..sort((a, b) => a.start.compareTo(b.start));

  /// Ngày học chứa một thời điểm (học sau nửa đêm vẫn tính cho ngày trước).
  DateTime studyDay(DateTime t) {
    final w = minutesOf(settings['wake'] as String? ?? '06:00');
    return dayOf(t.subtract(Duration(minutes: w > 0 ? w - 1 : 0)));
  }

  List<Block> blocksOn(DateTime day) => [for (final b in blocks) if (studyDay(b.start) == dayOf(day)) b];

  List<Task> remainingTasks() {
    final out = <Task>[];
    final today = studyDay(now);
    for (var i = 0; i < days; i++) {
      final d = addDays(startDay, i);
      if (!d.isBefore(today) && guitarMinutes(d) < guitarGoal) out.add(Task('guitar', dayKey(d), 'Luyện guitar', guitarGoal, day: i));
    }
    for (final l in lessons) {
      final p = store.get('lesson', l.id);
      if (p?['read'] != true) out.add(Task('lesson', l.id, l.title, settings['lessonMin'] as int? ?? 25));
      if (p?['quiz'] != true) out.add(Task('quiz', l.id, 'Quiz: ${l.title}', settings['quizMin'] as int? ?? 8));
    }
    for (final p in bank.all) {
      if (!problemDone(p.id)) out.add(Task('problem', p.id, p.label, p.minutes, diff: p.diff));
    }
    return out;
  }

  static const guitarGoal = 15;

  /// Tạo đề xuất; chưa ghi gì vào lịch cho tới khi người dùng xác nhận bằng [applyPlan].
  Plan propose() {
    final n = now;
    return makePlan(input, remainingTasks(), from: DateTime(n.year, n.month, n.day, n.hour, (n.minute ~/ 5 + 1) * 5), id: newId);
  }

  /// Vì sao đề xuất không có khung nào, để người dùng biết cần sửa gì.
  String emptyPlanReason() {
    if (remainingTasks().isEmpty) return 'Bạn đã xong hết mọi việc, không còn gì để xếp.';
    final i = input, left = [for (var d = 0; d < days; d++) if (i.awake(d).b.isAfter(now)) d];
    if (left.isEmpty) return 'Kế hoạch $days ngày (từ ${dayLabel(startDay)}) đã kết thúc nên không còn ngày nào để xếp.';
    if (left.every((d) => freeMinutes(d) < 8)) return 'Thời gian rảnh của các ngày còn lại đang là 0 phút.';
    return 'Các ngày còn lại không đủ khung trống: giờ rảnh quá ít, hoặc bị lớp học, giờ bận và giờ ngủ chiếm hết.';
  }

  /// Kéo dài kế hoạch để còn ít nhất [more] ngày kể từ hôm nay.
  void extendPlan(int more) {
    final past = DateTime.utc(now.year, now.month, now.day).difference(DateTime.utc(startDay.year, startDay.month, startDay.day)).inDays;
    set({'days': max(days, past + 1) + more});
  }

  /// Thay các khung chưa xong bằng đề xuất đã được người dùng đồng ý. Khung đã xong được giữ lại,
  /// trừ khi việc làm xong sớm còn chiếm đúng giờ mà lịch mới cần (tiến độ của việc đó không mất).
  void applyPlan(Plan p) => store.batch(() => _applyPlan(p));

  void _applyPlan(Plan p) {
    for (final b in [...blocks]) {
      if ((b.kind == 'break' ? b.end.isAfter(now) : !isDone(b)) || p.blocks.any((n) => n.span.overlaps(b.span))) store.delete('block', b.id);
    }
    for (final b in p.blocks) {
      store.put('block', b.id, b.toJson());
    }
    set({'planAt': now.millisecondsSinceEpoch});
  }

  bool isDone(Block b) => switch (b.kind) {
    'problem' => problemDone(b.ref),
    'lesson' => store.get('lesson', b.ref)?['read'] == true,
    'quiz' => store.get('lesson', b.ref)?['quiz'] == true,
    'guitar' => guitarMinutes(parseDay(b.ref)) >= guitarGoal,
    _ => !b.end.isAfter(now),
  };
  BlockState stateOf(Block b) {
    if (isDone(b)) return BlockState.done;
    if (!b.end.isAfter(now)) return BlockState.missed;
    if (!b.start.isAfter(now) || (b.kind == 'problem' && progress(b.ref)['tries'] != null)) return BlockState.doing;
    return BlockState.todo;
  }

  List<Block> get lateBlocks => [for (final b in blocks) if (b.kind != 'break' && stateOf(b) == BlockState.missed) b];

  /// Khung giờ sắp tới bị vướng lịch học thêm/giờ ngủ sau khi người dùng đổi lịch.
  List<(Block, String)> get conflicts {
    if (!ready) return const [];
    final i = input;
    return [
      for (final b in blocks)
        if (b.end.isAfter(now) && b.kind != 'break' && !isDone(b))
          if ((i.conflict(b.span) ?? _overlap(b)) case final String why) (b, why),
    ];
  }

  /// Hai máy cùng xác nhận lịch khi mất mạng có thể tạo ra hai việc trùng giờ.
  String? _overlap(Block b) {
    final l = blocks;
    for (var k = l.indexOf(b) - 1; k >= 0 && b.start.difference(l[k].start).inHours < 5; k--) {
      if (l[k].kind != 'break' && !isDone(l[k]) && l[k].span.overlaps(b.span)) return 'Trùng với "${l[k].title}"';
    }
    return null;
  }

  /// Kiểm tra trước khi người dùng tự dời một khung.
  String? moveProblem(Block b, DateTime start, int minutes) {
    final s = Span(start, start.add(Duration(minutes: minutes)));
    final c = input.conflict(s);
    if (c != null) return c;
    for (final o in blocks) {
      if (o.id != b.id && o.kind != 'break' && !isDone(o) && o.span.overlaps(s)) return 'Trùng với "${o.title}" (${hm(o.start)}–${hm(o.end)})';
    }
    return null;
  }

  // ---------------------------------------------------------------- Tiến độ

  Rec progress(String id) => store.get('progress', id) ?? const {};
  bool passed(String id) => progress(id)['ac'] == true;
  bool understood(String id) => progress(id)['quiz'] == true;

  /// "Tự đánh dấu" là do người dùng khai, luôn hiển thị tách khỏi "Mã chạy đúng".
  bool problemDone(String id) => passed(id) || progress(id)['self'] == true;
  int guitarMinutes(DateTime d) {
    final k = dayKey(d);
    return store.all('guitar').where((e) => e.value['date'] == k).fold<int>(0, (s, e) => s + (e.value['sec'] as int? ?? 0)) ~/ 60;
  }

  // ---------------------------------------------------------------- Chấm bài

  bool get canJudgeHere => sandbox is! NoSandbox;

  Future<JudgeResult> judgeProblem(Problem p, String source, {void Function(int, int)? progress}) async {
    final tl = p.timeLimit ?? 2000, ml = p.memLimit ?? 256;
    final JudgeResult r;
    if (canJudgeHere) {
      final tests = await bank.tests(p);
      r = await judge(sandbox, source, tests, (t, o) => bank.accepts(p, t, o), tlMs: tl, mlMb: ml, progress: progress);
    } else {
      r = await _remoteJudge(p, source, tl, ml, progress);
    }
    final old = this.progress(p.id);
    store.put('progress', p.id, {
      ...old,
      'tries': (old['tries'] as int? ?? 0) + (r.verdict == Verdict.unavailable || r.verdict == Verdict.noData ? 0 : 1),
      'last': r.verdict.name,
      'lastAt': now.millisecondsSinceEpoch,
      if (r.verdict == Verdict.ac) ...{'ac': true, 'acAt': old['acAt'] ?? now.millisecondsSinceEpoch, 'acTests': r.total},
    });
    return r;
  }

  Future<JudgeResult> _remoteJudge(Problem p, String source, int tl, int ml, void Function(int, int)? pr) async {
    if (!sync.connected) return JudgeResult(Verdict.unavailable, message: 'Chưa kết nối với máy tính. ${await sandbox.problem()}');
    final id = newId(), c = Completer<JudgeResult>();
    _waiting[id] = (c, pr);
    sync.send({'t': 'judge', 'id': id, 'p': p.id, 'src': source, 'tl': tl, 'ml': ml, 'tests': [for (final t in p.customTests) t.toJson()]});
    return c.future.timeout(const Duration(minutes: 5), onTimeout: () => JudgeResult(Verdict.unavailable, message: 'Máy tính không trả lời.')).whenComplete(() => _waiting.remove(id));
  }

  Future<void> _serveJudge(Map m) async {
    JudgeResult r;
    if (local['serveJudge'] != true) {
      r = JudgeResult(Verdict.unavailable, message: 'Máy tính chưa bật "Chấm bài giúp điện thoại đã ghép nối" (Cài đặt → Ghép nối).');
    } else if (!canJudgeHere) {
      r = JudgeResult(Verdict.unavailable, message: 'Thiết bị kia không chấm được bài.');
    } else {
      try {
        final id = '${m['p']}', p = bank.find(id);
        final own = p == null || p.custom ? <TestCase>[] : (await bank.tests(p)).where((t) => !t.custom).toList();
        final tests = [...own, for (final t in m['tests'] as List) TestCase.from(t as Map)];
        var last = 0;
        r = await judge(sandbox, m['src'] as String, tests, (t, o) => p == null ? false : bank.accepts(p, t, o), tlMs: (m['tl'] as int).clamp(100, 20000), mlMb: (m['ml'] as int).clamp(16, 1024), progress: (a, b) {
          final t = DateTime.now().millisecondsSinceEpoch;
          if (t - last > 300) sync.send({'t': 'judgeProgress', 'id': m['id'], 'a': a, 'b': b});
          if (t - last > 300) last = t;
        });
      } catch (e) {
        r = JudgeResult(Verdict.unavailable, message: 'Lỗi khi chấm: $e');
      }
    }
    sync.send({'t': 'judgeResult', 'id': m['id'], 'r': r.toJson()});
  }

  void _onMessage(Map m) {
    switch (m['t']) {
      case 'call':
        calls.remote('${m['state']}');
        _pushFocus();
        notifyListeners();
      case 'connected':
        sync.send({'t': 'call', 'state': calls.localActive ? 'ringing' : 'idle'});
      case 'disconnected':
        calls.lost(now);
        for (final w in [..._waiting.values]) {
          if (!w.$1.isCompleted) w.$1.complete(JudgeResult(Verdict.unavailable, message: 'Mất kết nối với máy tính khi đang chấm.'));
        }
      case 'judge':
        _serveJudge(m);
      case 'judgeProgress':
        _waiting['${m['id']}']?.$2?.call(m['a'] as int, m['b'] as int);
      case 'judgeResult':
        final w = _waiting['${m['id']}'];
        if (w != null && !w.$1.isCompleted) w.$1.complete(JudgeResult.from(m['r'] as Map));
    }
  }

  // ---------------------------------------------------------------- Chế độ tập trung

  String _callState = 'idle';
  String? lockWarning;
  bool get focusOn => settings['focus'] == true;
  List<String> blockedApps([String? os]) => [for (final x in (store.get('focus', os ?? Platform.operatingSystem)?['apps'] as List? ?? const [])) '$x'];

  DateTime nextSleep(DateTime t) {
    final i = input, d = studyDay(t);
    return at(d, i.sleep <= i.wake ? i.sleep + 1440 : i.sleep);
  }

  List<Deadline> get _deadlines {
    if (!ready || !focusOn) return const [];
    final x = store.get('focus', 'exit')?['until'] as int?;
    return deadlines(
      blocks: blocks,
      done: isDone,
      now: now,
      graceMinutes: settings['grace'] as int? ?? 10,
      maxHours: settings['maxLock'] as int? ?? 3,
      nextSleep: nextSleep,
      exitedUntil: x == null ? null : DateTime.fromMillisecondsSinceEpoch(x),
    );
  }

  Deadline? get lock => activeLock(_deadlines, now);
  bool get suspendedByCall => calls.suspended(now);

  String _lastPush = '';
  void _pushFocus() {
    if (!Native.supported) return;
    final ds = _deadlines, apps = blockedApps();
    final a = {
      'on': (focusOn || playWatch) && apps.isNotEmpty,
      'apps': apps,
      'suspended': suspendedByCall,
      'deadlines': [for (final d in ds.take(80)) d.toJson()],
    };
    final s = '$a';
    if (s == _lastPush) return;
    _lastPush = s;
    native.call<void>('focus', a).catchError((Object e) {
      lockWarning = 'Không bật được chế độ khóa: $e';
      notifyListeners();
    });
  }

  // ---------------------------------------------------------------- Quay video học (chỉ khi người dùng bấm, chỉ lưu trên máy này)

  final record = ValueNotifier<RecordView>(const RecordView());
  final preview = ValueNotifier<({int w, int h, Uint8List rgba})?>(null);
  bool get _recCamera => record.value.busy && record.value.kind != 'screen';
  List<Rec> get recordings => [for (final r in store.get('local', 'rec')?['list'] as List? ?? const []) Rec.from(r as Map)];

  Future<void> recordStart(String kind, int speed) async {
    if (record.value.busy) return;
    record.value = RecordView(kind: kind, speed: speed);
    if (kind != 'screen') {
      // Nhường camera: chờ phần nhắc tập trung tắt hẳn.
      await cameraSync();
      for (var i = 0; i < 50 && (_camBusy || _camLive); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
    }
    final err = await native.call<String>('recordStart', {'kind': kind, 'speed': speed}).catchError((Object e) => '$e');
    if (err != null) _recordEnd(err);
  }

  Future<void> recordStop() async {
    final v = record.value;
    if (!v.busy || v.stopping) return;
    record.value = RecordView(kind: v.kind, speed: v.speed, since: v.since, stopping: true);
    final err = await native.call<String>('recordStop').catchError((Object e) => '$e');
    if (err != null) _recordEnd(err);
  }

  void _recordEnd(String s) {
    record.value = const RecordView();
    preview.value = null;
    notice.value = s;
    cameraSync();
  }

  void _onRecord(Map e) {
    final v = record.value;
    switch (e['state']) {
      case 'started':
        if (!v.busy || v.stopping) {
          // Đã bấm dừng trong lúc chuẩn bị (ví dụ lúc Android còn hỏi quyền).
          native.call<String>('recordStop').catchError((Object _) => null);
        }
        if (v.busy) record.value = RecordView(kind: v.kind, speed: v.speed, since: now, stopping: v.stopping);
      case 'preview':
        if (v.busy) preview.value = (w: e['w'] as int, h: e['h'] as int, rgba: e['rgba'] as Uint8List);
      case 'done':
        final at = v.since ?? now;
        store.put('local', 'rec', {
          'list': [
            {'path': e['path'], 'kind': v.kind ?? 'screen', 'speed': v.speed, 'at': at.millisecondsSinceEpoch, 'secs': now.difference(at).inSeconds},
            ...recordings.take(29),
          ],
        });
        _recordEnd([if (e['note'] is String) e['note'], 'Đã lưu video.'].join(' '));
      case 'error':
        _recordEnd('${e['message']}');
    }
  }

  Future<void> openVideo(String path) async {
    final err = await native.call<String>('openVideo', {'path': path}).catchError((Object e) => '$e');
    if (err != null) notice.value = err;
  }

  // ---------------------------------------------------------------- Nhắc khi mở ứng dụng giải trí trong giờ học

  /// Chỉ ở máy này, chỉ xét các ứng dụng người dùng đã chọn; chỉ nhắc, không khóa.
  bool get playWatch => local['playWatch'] != false;
  static const playAfter = 60;
  bool _playBusy = false, _playNudged = false;
  int _playSec = 0;
  DateTime? _playAt, _playGone;
  final _playNew = <String, int>{};

  /// Số giây mỗi ứng dụng giải trí được mở trong giờ học hôm nay (không đồng bộ).
  Map<String, int> get playedToday {
    final r = store.get('local', 'play');
    return r?['day'] == dayKey(studyDay(now)) ? {for (final e in (r!['apps'] as Map).entries) '${e.key}': e.value as int} : const {};
  }

  void _savePlay() {
    if (_playNew.isEmpty) return;
    final m = {...playedToday};
    _playNew.forEach((k, v) => m[k] = (m[k] ?? 0) + v);
    _playNew.clear();
    store.put('local', 'play', {'day': dayKey(studyDay(now)), 'apps': m});
  }

  Future<void> playSync() async {
    if (_playBusy) return;
    final b = studying, apps = blockedApps(), x = store.get('focus', 'exit')?['until'] as int? ?? 0;
    String? name;
    if (playWatch && b != null && apps.isNotEmpty && lock == null && !suspendedByCall && now.millisecondsSinceEpoch >= x) {
      _playBusy = true;
      // Phần mã gốc chỉ trả về tên khi ứng dụng đang mở nằm trong danh sách, và không trong cuộc gọi.
      name = await native.call<String>('front', {'apps': apps}).catchError((Object _) => null);
      _playBusy = false;
    }
    final t = now, dt = _playAt == null ? 0 : t.difference(_playAt!).inSeconds.clamp(0, 10);
    _playAt = t;
    if (name == null) {
      _savePlay();
      _playGone ??= t;
      // Rời đi đủ một phút mới tính là lần chơi khác.
      if (t.difference(_playGone!).inSeconds >= 60) {
        _playSec = 0;
        _playNudged = false;
      }
      return;
    }
    _playGone = null;
    _playSec += dt;
    _playNew[name] = (_playNew[name] ?? 0) + dt;
    if (_playNew.values.fold<int>(0, (a, v) => a + v) >= 60) _savePlay();
    if (!_playNudged && _playSec >= playAfter) {
      _playNudged = true;
      _savePlay();
      final s = 'Đang là giờ học "${b!.title}" mà bạn đang mở $name. Quay lại học nhé?';
      notice.value = s;
      await native.call<void>('nudge', {'text': s}).catchError((Object _) {});
    }
  }

  /// Thoát khẩn cấp: tạm dừng khóa 60 phút trên cả hai máy.
  void emergencyExit() => store.put('focus', 'exit', {'until': now.add(const Duration(minutes: 60)).millisecondsSinceEpoch});

  void _onNative(Map e) {
    switch (e['t']) {
      case 'call':
        _callState = '${e['state']}';
        calls.local(_callState);
        sync.send({'t': 'call', 'state': _callState});
        _pushFocus();
        notifyListeners();
      case 'exit':
        emergencyExit();
      case 'blocked':
        lockWarning = null;
        notice.value = 'Đã khóa ${e['name'] ?? e['app']} cho tới khi xong: ${lock?.title ?? 'việc đang trễ'}';
        notifyListeners();
      case 'blockFailed':
        lockWarning = 'KHÔNG khóa được ${e['name'] ?? e['app']}: ${e['why'] ?? 'hệ điều hành từ chối'}';
        notifyListeners();
      case 'face':
        final st = '${e['state']}', c = (e['confidence'] as num?)?.toDouble() ?? 0;
        _face(st, c);
      case 'record':
        _onRecord(e);
      case 'cameraError':
        _camOn = _camLive = false;
        cameraSync();
        notice.value = 'Đã tắt camera: ${e['message']}';
    }
  }

  // ---------------------------------------------------------------- Camera (mặc định tắt)

  /// Người dùng đã bật tính năng. Camera thật chỉ chạy khi [_camWant] đúng.
  bool _camOn = false, _camLive = false, _camBusy = false, _reminded = false;
  DateTime? _camPause, _awaySince;
  TextEditingValue? _typed;

  /// Việc C++ hoặc giải thuật đang tới giờ và chưa xong (không tính guitar, giờ nghỉ).
  Block? get studying {
    final t = now;
    for (final b in blocks) {
      if (const {'problem', 'lesson', 'quiz'}.contains(b.kind) && !b.start.isAfter(t) && b.end.isAfter(t) && !isDone(b)) return b;
    }
    return null;
  }

  bool get _camPaused => _camPause?.isAfter(now) ?? false;
  bool get _camWant => _camOn && !_camPaused && !_recCamera && studying != null;

  /// Không tự mở camera khi cửa sổ đang ẩn: người dùng phải thấy thanh báo.
  bool get _visible => const {null, AppLifecycleState.resumed, AppLifecycleState.inactive}.contains(WidgetsBinding.instance.lifecycleState);

  Future<void> cameraOn() async {
    if (!native.hasCamera) {
      notice.value = 'Thiết bị này không hỗ trợ.';
      return;
    }
    _camOn = true;
    _camPause = null;
    await cameraSync();
  }

  Future<void> cameraOff() async {
    _camOn = false;
    _camPause = null;
    await cameraSync();
  }

  /// Tạm ngừng (tắt hẳn camera) khi viết ra giấy hoặc bận việc khác.
  Future<void> cameraPause(int minutes) async {
    _camPause = now.add(Duration(minutes: minutes));
    await cameraSync();
  }

  Future<void> cameraResume() async {
    _camPause = null;
    await cameraSync();
  }

  /// Bật hoặc tắt camera thật cho khớp với giờ học; gọi định kỳ và mỗi khi trạng thái đổi.
  Future<void> cameraSync() async {
    if (!_camOn && !_camLive && !camera.value.on) return;
    _showCamera();
    if (_camBusy) return;
    _camBusy = true;
    try {
      while (_camWant != _camLive) {
        if (_camLive) {
          _camLive = false;
          await native.call<void>('cameraStop').catchError((Object _) {});
        } else {
          if (!_visible) break;
          _awaySince = null;
          _reminded = false;
          _camLive = true;
          final err = await native.call<String>('cameraStart').catchError((Object e) => '$e');
          if (err != null) {
            _camLive = _camOn = false;
            notice.value = 'Không bật được camera: $err';
          }
        }
        _showCamera();
      }
    } finally {
      _camBusy = false;
    }
  }

  void _showCamera() {
    final v = camera.value;
    if (!_camOn) {
      camera.value = const CameraView(false, '', 0);
    } else if (_camPaused) {
      camera.value = CameraView(true, 'Tạm nghỉ tới ${hm(_camPause!)}, camera đang tắt', 0, paused: true);
    } else if (_recCamera) {
      camera.value = const CameraView(true, 'Đang quay video bằng camera nên tạm không nhắc', 0);
    } else if (!_camLive) {
      camera.value = const CameraView(true, 'Chờ tới giờ học C++ hoặc giải thuật, camera đang tắt', 0);
    } else if (!v.live) {
      camera.value = const CameraView(true, 'Đang khởi động…', 0, live: true);
    }
  }

  /// Gõ, bấm hay cuộn trong ứng dụng cũng là đang học, không cần thấy mặt.
  void active() {
    _awaySince = null;
    _reminded = false;
  }

  /// Bàn phím ảo không sinh sự kiện phím, nên so nội dung ô đang nhập.
  void _checkTyping() {
    final v = FocusManager.instance.primaryFocus?.context?.findAncestorStateOfType<EditableTextState>()?.textEditingValue;
    if (v != null && _typed != null && v.text != _typed!.text) active();
    _typed = v;
  }

  void _face(String st, double conf) {
    if (!_camLive || !_camWant) return;
    final t = now;
    _checkTyping();
    if (st == 'face') {
      active();
      camera.value = CameraView(true, 'Thấy khuôn mặt hướng về camera', conf, live: true);
      return;
    }
    _awaySince ??= t;
    camera.value = const CameraView(true, 'Không thấy khuôn mặt (có thể bạn đang cúi viết, hoặc thiếu sáng)', 0, live: true);
    // Chỉ nhắc nhẹ, mỗi lần vắng một lần; không ảnh hưởng tới khóa ứng dụng hay tiến độ.
    if (!_reminded && t.difference(_awaySince!).inSeconds >= (local['camRemind'] as int? ?? 120)) {
      _reminded = true;
      notice.value = 'Nhắc nhẹ: bạn vẫn đang học chứ? (camera không chắc chắn, bỏ qua nếu bạn đang viết ra giấy)';
    }
  }
}

class RecordView {
  const RecordView({this.kind, this.speed = 1, this.since, this.stopping = false});

  /// null: không quay. [since] null: đang chuẩn bị (hoặc chờ cấp quyền).
  final String? kind;
  final int speed;
  final DateTime? since;
  final bool stopping;
  bool get busy => kind != null;
}

class CameraView {
  const CameraView(this.on, this.text, this.confidence, {this.live = false, this.paused = false});

  /// [on]: người dùng đã bật tính năng. [live]: camera thật đang chạy.
  final bool on, live, paused;
  final String text;
  final double confidence;
}

class AppScope extends InheritedNotifier<App> {
  const AppScope({super.key, required App app, required super.child}) : super(notifier: app);
  static App of(BuildContext c) => c.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
  static App read(BuildContext c) => c.getInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
