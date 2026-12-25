import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' show ImageByteFormat;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hoctap13/core/app.dart';
import 'package:hoctap13/core/bank.dart';
import 'package:hoctap13/core/judge.dart';
import 'package:hoctap13/core/native.dart';
import 'package:hoctap13/core/store.dart';
import 'package:hoctap13/core/sync.dart';
import 'package:hoctap13/main.dart';
import 'package:material_ui/material_ui.dart';

class FakeNative extends Native {
  final ev = StreamController<Map>.broadcast(sync: true);
  bool live = false;
  String? error, front;
  final nudges = <String>[], calls = <String>[];
  bool? liveAtRecord;
  Completer<void>? hold;
  @override
  Stream<Map> get events => ev.stream;
  @override
  bool get hasCamera => true;
  @override
  Future<T?> call<T>(String m, [Map<String, Object?>? a]) async {
    if (m == 'cameraStart') {
      await hold?.future;
      if (error != null) return error as T;
      live = true;
    }
    if (m == 'cameraStop') live = false;
    if (m.startsWith('record') || m == 'openVideo') calls.add('$m ${a ?? ''}'.trim());
    if (m == 'recordStart') liveAtRecord = live;
    if (m == 'front') return front as T?;
    if (m == 'nudge') nudges.add('${a!['text']}');
    return null;
  }
}

class Rig {
  Rig() {
    store.put('settings', 'main', {'start': '2027-01-04'});
    block('problem', 8, 9, '1');
    block('break', 9, 10);
    block('guitar', 10, 11, '2027-01-04');
    block('lesson', 11, 12, '1');
    app = App(store: store, bank: Bank(store, null), sync: SyncService(store, isHost: true), sandbox: NoSandbox(), native: native, clock: () => t);
    app.notice.addListener(() {
      if (app.notice.value != null) notes.add(app.notice.value!);
      app.notice.value = null;
    });
  }
  final store = Store(), native = FakeNative(), notes = <String>[];
  late final App app;
  DateTime t = DateTime(2027, 1, 4, 8);
  void block(String k, int a, int b, [String ref = '']) => store.put('block', '$k$a', {
    'kind': k, 'ref': ref, 'title': k, 's': DateTime(2027, 1, 4, a).millisecondsSinceEpoch, 'e': DateTime(2027, 1, 4, b).millisecondsSinceEpoch, //
  });
  void at(int h, [int m = 0]) => t = DateTime(2027, 1, 4, h, m);

  /// Mỗi giây một khung hình, như phần mã gốc.
  void frames(int s, {bool face = false}) {
    for (var i = 0; i < s; i++) {
      t = t.add(const Duration(seconds: 1));
      native.ev.add({'t': 'face', 'state': face ? 'face' : 'none', 'confidence': face ? 1.0 : 0.0});
    }
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  Future<Rig> rig() async {
    final r = Rig();
    await r.app.init();
    addTearDown(r.app.dispose);
    return r;
  }

  test('camera chỉ chạy trong giờ C++ hoặc giải thuật', () async {
    final r = await rig();
    await r.app.cameraSync();
    expect(r.native.live, isFalse, reason: 'mặc định tắt');
    r.at(7);
    await r.app.cameraOn();
    expect((r.native.live, r.app.camera.value.on), (false, true), reason: 'ngoài lịch');
    for (final (h, want) in [(8, true), (9, false), (10, false), (11, true), (12, false)]) {
      r.at(h);
      await r.app.cameraSync();
      expect((h, r.native.live, r.app.camera.value.live), (h, want, want));
      r.frames(want ? 0 : 300);
    }
    expect(r.notes, isEmpty);
    r.at(11, 5);
    await r.app.cameraSync();
    await r.app.cameraOff();
    expect((r.native.live, r.app.camera.value.on), (false, false));
    await r.app.cameraSync();
    expect(r.native.live, isFalse, reason: 'đã tắt thì không tự bật lại');
  });

  test('mỗi lần vắng nhắc một lần, thao tác tính là đang học', () async {
    final r = await rig();
    await r.app.cameraOn();
    r.frames(119);
    expect(r.notes, isEmpty);
    r.frames(600);
    expect(r.notes.length, 1);
    r.frames(1, face: true);
    r.frames(125);
    expect(r.notes.length, 2);
    r.frames(1, face: true);
    for (var i = 0; i < 6; i++) {
      r.frames(100);
      r.app.active();
    }
    expect(r.notes.length, 2);
  });

  test('tạm nghỉ tắt camera, hết giờ nghỉ tự chạy lại', () async {
    final r = await rig();
    await r.app.cameraOn();
    await r.app.cameraPause(15);
    expect((r.native.live, r.app.camera.value.paused), (false, true));
    r.frames(300);
    expect(r.notes, isEmpty);
    r.at(8, 16);
    await r.app.cameraSync();
    expect(r.native.live, isTrue);
    await r.app.cameraPause(30);
    await r.app.cameraResume();
    expect(r.native.live, isTrue);
  });

  test('lỗi camera, và bấm tắt trong lúc camera đang mở', () async {
    final r = await rig();
    r.native.error = 'bận';
    await r.app.cameraOn();
    expect((r.app.camera.value.on, r.notes.length), (false, 1));
    r.native.error = null;
    r.native.hold = Completer();
    final f = r.app.cameraOn();
    await r.app.cameraOff();
    r.native.hold!.complete();
    await f;
    expect((r.native.live, r.app.camera.value.on), (false, false));
    r.native.hold = null;
    await r.app.cameraOn();
    r.native.ev.add({'t': 'cameraError', 'message': 'x'});
    expect(r.app.camera.value.on, isFalse);
  });

  test('không tự mở camera khi cửa sổ đang ẩn', () async {
    final r = await rig();
    final b = TestWidgetsFlutterBinding.instance;
    r.at(7);
    await r.app.cameraOn();
    for (final s in [AppLifecycleState.inactive, AppLifecycleState.hidden]) {
      b.handleAppLifecycleStateChanged(s);
    }
    r.at(8);
    await r.app.cameraSync();
    expect(r.native.live, isFalse);
    for (final s in [AppLifecycleState.inactive, AppLifecycleState.resumed]) {
      b.handleAppLifecycleStateChanged(s);
    }
    await r.app.cameraSync();
    expect(r.native.live, isTrue);
  });

  test('quay camera: nhường camera, lưu danh sách trên máy, rồi nhắc tập trung chạy lại', () async {
    final r = await rig();
    await r.app.cameraOn();
    expect(r.native.live, isTrue);
    await r.app.recordStart('cam', 100);
    expect(r.native.liveAtRecord, isFalse, reason: 'camera phải rảnh trước khi quay');
    expect(r.native.calls, ['recordStart {kind: cam, speed: 100}']);
    r.native.ev.add({'t': 'record', 'state': 'started'});
    r.t = r.t.add(const Duration(minutes: 50));
    await r.app.cameraSync();
    expect((r.native.live, r.app.record.value.since != null), (false, true));
    await r.app.recordStart('screen', 1);
    expect(r.native.calls.length, 1, reason: 'đang quay thì không quay chồng');
    await r.app.recordStop();
    expect(r.app.record.value.stopping, isTrue);
    r.native.ev.add({'t': 'record', 'state': 'done', 'path': '/v/a.mp4'});
    await r.app.cameraSync();
    expect((r.app.record.value.busy, r.native.live), (false, true));
    expect(r.app.recordings.single, {'path': '/v/a.mp4', 'kind': 'cam', 'speed': 100, 'at': DateTime(2027, 1, 4, 8).millisecondsSinceEpoch, 'secs': 3000});
    expect(r.store.export().containsKey('local'), isFalse);
  });

  test('quay: báo lỗi, và bấm dừng khi còn đang chuẩn bị', () async {
    final r = await rig();
    await r.app.recordStart('screen', 1);
    r.native.ev.add({'t': 'record', 'state': 'error', 'message': 'thiếu'});
    expect((r.app.record.value.busy, r.notes.last), (false, 'thiếu'));
    expect(r.app.recordings, isEmpty);
    await r.app.recordStart('screen', 1);
    await r.app.recordStop();
    r.native.calls.clear();
    r.native.ev.add({'t': 'record', 'state': 'started'});
    expect(r.native.calls, ['recordStop']);
  });

  testWidgets('trang quay video: chữ lớn, màn nhỏ, xem trước, dừng', (t) async {
    t.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    t.view.physicalSize = const Size(360, 1500);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final r = Rig();
    await t.runAsync(r.app.bank.load);
    await t.runAsync(r.app.init);
    await t.pumpWidget(StudyApp(r.app));
    await t.pump();
    await t.tap(find.text('Quay video học'));
    await t.pumpAndSettle();
    expect(find.textContaining('dài 00:36'), findsOneWidget);
    await t.tap(find.text('Bắt đầu quay'));
    await t.pump();
    r.native.ev.add({'t': 'record', 'state': 'started'});
    await t.pump();
    await t.runAsync(() async {
      r.native.ev.add({'t': 'record', 'state': 'preview', 'w': 2, 'h': 2, 'rgba': Uint8List(16)});
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    r.t = r.t.add(const Duration(minutes: 5));
    await t.pump(const Duration(seconds: 1));
    expect(find.byType(RawImage), findsWidgets);
    expect(find.text('Đang quay camera 05:00 • video x100 dài 00:03'), findsOneWidget);
    await t.tap(find.text('Dừng quay'));
    await t.pump();
    expect(find.text('Đang lưu…'), findsOneWidget);
    r.native.ev.add({'t': 'record', 'state': 'done', 'path': '/v/a.mp4'});
    await t.pumpAndSettle();
    await t.pump(const Duration(seconds: 6));
    await t.pumpAndSettle();
    await t.scrollUntilVisible(find.text('Mở'), 200, scrollable: find.byType(Scrollable).last);
    await t.pumpAndSettle();
    await t.tap(find.text('Mở'));
    expect(r.native.calls.last, 'openVideo {path: /v/a.mp4}');
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
    await t.runAsync(() async => r.app.dispose());
  });

  test('nhắc một lần mỗi lần chơi, chỉ trong giờ học và với ứng dụng đã chọn', () async {
    final r = await rig();
    Future<void> go(int s) async {
      for (var i = 0; i < s; i += 5) {
        r.t = r.t.add(const Duration(seconds: 5));
        await r.app.playSync();
      }
    }

    r.native.front = 'YouTube';
    await go(300);
    expect(r.native.nudges, isEmpty, reason: 'chưa chọn ứng dụng nào');
    r.store.put('focus', Platform.operatingSystem, {'apps': ['yt']});
    r.native.front = null;
    await go(300);
    expect(r.app.playedToday, isEmpty);
    r.native.front = 'YouTube';
    await go(55);
    expect(r.native.nudges, isEmpty);
    await go(600);
    expect(r.native.nudges.length, 1);
    expect(r.native.nudges.single, contains('YouTube'));
    r.native.front = null;
    await go(20);
    r.native.front = 'YouTube';
    await go(100);
    expect(r.native.nudges.length, 1, reason: 'rời đi chưa tới một phút');
    r.native.front = null;
    await go(70);
    final sum = r.app.playedToday['YouTube']!;
    expect(sum, inInclusiveRange(740, 770));
    r.native.front = 'YouTube';
    await go(70);
    expect(r.native.nudges.length, 2);
    // Giờ nghỉ, giờ guitar, cuộc gọi, thoát khẩn cấp, tắt tính năng: không nhắc.
    for (final h in [9, 10]) {
      r.at(h);
      await go(300);
    }
    r.at(11);
    r.app.calls.local('ringing');
    await go(300);
    r.app.calls.local('idle');
    r.app.setLocal({'playWatch': false});
    await go(300);
    r.app.setLocal({'playWatch': true});
    r.app.emergencyExit();
    await go(300);
    expect(r.native.nudges.length, 2);
    expect(r.store.shouldSync('local'), isFalse);
  });

  testWidgets('thanh camera: chữ lớn, màn nhỏ, tạm nghỉ; gõ bàn phím ảo tính là đang học', (t) async {
    t.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    t.view.physicalSize = const Size(360, 780);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final r = Rig();
    await t.runAsync(r.app.bank.load);
    await t.runAsync(r.app.init);
    await t.pumpWidget(RepaintBoundary(child: StudyApp(r.app)));
    await r.app.cameraOn();
    await t.pump();
    expect(find.text('Tắt camera'), findsOneWidget);
    if (Platform.environment['SHOT'] case final String d) {
      await t.runAsync(() async {
        final i = await (t.firstRenderObject(find.byType(RepaintBoundary)) as RenderRepaintBoundary).toImage();
        File('$d/camera.png').writeAsBytesSync((await i.toByteData(format: ImageByteFormat.png))!.buffer.asUint8List());
      });
    }
    await t.tap(find.text('Đang viết ra giấy / bận việc khác'));
    await t.pumpAndSettle();
    await t.tap(find.text('Tạm nghỉ 30 phút'));
    await t.pumpAndSettle();
    expect(r.native.live, isFalse);
    expect(find.textContaining('Tạm nghỉ tới 08:30'), findsOneWidget);
    await t.tap(find.text('Nhắc lại từ bây giờ'));
    await t.pumpAndSettle();
    expect(r.native.live, isTrue);
    expect(t.takeException(), isNull);
    // Chạm vào màn hình
    r.frames(100);
    await t.tapAt(const Offset(180, 600));
    r.frames(100);
    expect(r.notes, isEmpty);
    await t.pumpWidget(const SizedBox());
    // Ô nhập có thật, nhận chữ qua bàn phím ảo
    final c = TextEditingController();
    addTearDown(c.dispose);
    await t.pumpWidget(MaterialApp(home: Scaffold(body: TextField(controller: c, autofocus: true))));
    await t.pump();
    r.app.active();
    for (var i = 0; i < 5; i++) {
      r.frames(100);
      t.testTextInput.enterText('int a$i;');
      await t.pump();
    }
    expect(c.text, 'int a4;');
    expect(r.notes, isEmpty);
    r.frames(130);
    expect(r.notes.length, 1);
    await t.pumpWidget(const SizedBox());
    await t.runAsync(() async => r.app.dispose());
  });
}
