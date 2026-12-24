import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hoctap13/core/app.dart';
import 'package:hoctap13/core/bank.dart';
import 'package:hoctap13/core/judge.dart';
import 'package:hoctap13/core/store.dart';
import 'package:hoctap13/core/sync.dart';
import 'package:hoctap13/main.dart';
import 'package:material_ui/material_ui.dart';

/// Đặt SHOT=<thư mục> (và PACK=<gói đề .zip>) để chụp hình từng màn hình.
final shot = Platform.environment['SHOT'], pack = Platform.environment['PACK'];

class FakeSandbox extends Sandbox {
  FakeSandbox(this.out);
  final String Function(String) out;
  @override
  String get name => 'máy thử';
  @override
  Future<String?> problem() async => null;
  @override
  Future<Directory> workDir() async => Directory.systemTemp.createTempSync('ht13t');
  @override
  Future<String?> compile(Directory d, String s) async => s.contains('LOI') ? 'main.cpp:1: error: LOI' : null;
  @override
  Future<RunOut> run(Directory d, String i, int tl, int ml) async => RunOut('ok', 1, 1000, out(i), '');
}

Future<App> make(WidgetTester t, {DateTime? now, String Function(String)? out, Map<String, dynamic>? set}) async {
  final store = Store();
  final dir = Directory.systemTemp.createTempSync('ht13pack');
  addTearDown(() => dir.deleteSync(recursive: true));
  final bank = Bank(store, dir);
  await t.runAsync(() async {
    await bank.load();
    if (pack != null) await bank.importPack(File(pack!).readAsBytesSync());
  });
  if (set != null) store.put('settings', 'main', set);
  final app = App(store: store, bank: bank, sync: SyncService(store, isHost: true), sandbox: FakeSandbox(out ?? (_) => ''), clock: () => now ?? DateTime(2027, 1, 4, 7));
  addTearDown(app.dispose);
  return app;
}

final key = GlobalKey();
Future<void> open(WidgetTester t, App app, Size s, {double scale = 1}) async {
  t.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  t.view.physicalSize = s;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(RepaintBoundary(key: key, child: StudyApp(app)));
  await t.pump(const Duration(milliseconds: 500));
}

Future<void> snap(WidgetTester t, String n) async {
  expect(t.takeException(), isNull, reason: n);
  if (shot == null) return;
  await t.pump();
  await t.runAsync(() async {
    final i = await (key.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage();
    final b = await i.toByteData(format: ui.ImageByteFormat.png);
    File('$shot/$n.png').writeAsBytesSync(b!.buffer.asUint8List());
  });
}

Future<void> settle(WidgetTester t) async {
  for (var i = 0; i < 6; i++) {
    await t.pump(const Duration(milliseconds: 200));
  }
}

Future<void> nav(WidgetTester t, IconData i) async {
  final bar = find.byType(NavigationBar).evaluate().isEmpty ? find.byType(NavigationRail) : find.byType(NavigationBar);
  await t.tap(find.descendant(of: bar, matching: find.byIcon(i)));
  await settle(t);
}

/// Cho các việc đọc tệp/ảnh thật chạy xong.
Future<void> real(WidgetTester t, Future<void> Function() f) async {
  await t.runAsync(() async {
    await f();
    for (var i = 0; i < 5; i++) {
      await t.pump(const Duration(milliseconds: 100));
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
  });
  await settle(t);
}

const base = {'start': '2027-01-04', 'days': 13, 'wake': '06:00', 'sleep': '23:00', 'free': 360, 'freeBy': <String, int>{}};
const phone = Size(400, 850), desk = Size(1280, 800);

void main() {
  setUpAll(() async {
    final r = '${Platform.environment['FLUTTER_ROOT'] ?? '/opt/flutter'}/bin/cache/artifacts/material_fonts';
    for (final (f, l) in [('Roboto', ['Roboto-Regular.ttf', 'Roboto-Medium.ttf', 'Roboto-Bold.ttf']), ('MaterialIcons', ['MaterialIcons-Regular.otf'])]) {
      final x = FontLoader(f);
      for (final n in l) {
        x.addFont(Future.value(ByteData.sublistView(File('$r/$n').readAsBytesSync())));
      }
      await x.load();
    }
  });

  testWidgets('thiết lập lần đầu rồi xem và xác nhận đề xuất lịch', (t) async {
    final app = await make(t);
    await open(t, app, phone);
    await snap(t, '01_thietlap');
    await t.tap(find.text('Tiếp tục').hitTestable());
    await settle(t);
    await snap(t, '02_ranh');
    await t.drag(find.byType(Stepper), const Offset(0, -700));
    await settle(t);
    await t.tap(find.text('Tiếp tục').hitTestable());
    await settle(t);
    await t.tap(find.text('Thêm lớp học thêm').hitTestable());
    await settle(t);
    await snap(t, '03_lophoc');
    await t.enterText(find.byType(TextField).last, 'Toán');
    await t.tap(find.text('Lưu'));
    await settle(t);
    expect(find.text('Toán'), findsOneWidget);
    await t.tap(find.text('Xong, xem đề xuất lịch').hitTestable());
    await settle(t);
    expect(app.ready, isTrue);
    if (find.text('Xem đề xuất').evaluate().isNotEmpty) {
      await t.tap(find.text('Xem đề xuất'));
      await settle(t);
    }
    expect(app.blocks, isEmpty, reason: 'chưa xác nhận thì chưa ghi lịch');
    await snap(t, '04_dexuat');
    await t.tap(find.text('Xác nhận lịch này'));
    await settle(t);
    expect(app.blocks, isNotEmpty);
    expect(app.conflicts, isEmpty);
    await snap(t, '05_homnay');
  });

  for (final (n, s, z) in [('dt', phone, 1.0), ('mt', desk, 1.0), ('to', const Size(360, 740), 1.6)]) {
    testWidgets('mở mọi màn hình ($n)', (t) async {
      final app = await make(t, set: base);
      app.applyPlan(app.propose());
      await open(t, app, s, scale: z);
      await snap(t, '${n}_homnay');
      for (final (i, x) in ['Lịch', 'Bài C++', 'Thuật toán', 'Guitar', 'Cài đặt'].indexed) {
        await nav(t, [Icons.calendar_month, Icons.code, Icons.school, Icons.music_note, Icons.settings][i]);
        await snap(t, '${n}_${i + 1}');
        expect(find.text(x), findsWidgets);
      }
      for (final x in ['Khóa ứng dụng khi trễ hạn', 'Ghép nối điện thoại và máy tính', 'Gói đề từ sách', 'Trình biên dịch C++', 'Camera nhắc tập trung']) {
        await t.ensureVisible(find.text(x));
        await t.tap(find.text(x));
        await settle(t);
        await snap(t, '${n}_cd_${x.split(' ').first}');
        await t.tap(find.byType(BackButton));
        await settle(t);
      }
    });

    testWidgets('bài tập: sai, lỗi biên dịch, đúng, rồi câu hỏi hiểu bài ($n)', (t) async {
      var ok = false;
      late Map<String, String> ans;
      final app = await make(t, set: base, out: (i) => ok ? ans[i]! : 'sai');
      final p = app.bank.find('2')!;
      ans = {for (final c in (await t.runAsync(() => app.bank.tests(p)))!) c.input: c.expected};
      await open(t, app, s, scale: z);
      await nav(t, Icons.code);
      await t.scrollUntilVisible(find.text(p.title), 200, scrollable: find.byType(Scrollable).first, maxScrolls: 20);
      await t.ensureVisible(find.text(p.title));
      await settle(t);
      await real(t, () => t.tap(find.text(p.title)));
      await snap(t, '${n}_bai');
      Future<void> judgeIt() async {
        final b = find.text('Biên dịch và chấm');
        await t.scrollUntilVisible(b, 300, scrollable: find.byType(Scrollable).at(s == desk ? 1 : 0), maxScrolls: 60);
        await t.ensureVisible(b);
        await settle(t);
        await real(t, () => t.tap(b));
      }

      await judgeIt();
      expect(app.progress(p.id)['last'], 'wa');
      expect(app.passed(p.id), isFalse);
      expect(app.understood(p.id), isFalse);
      await snap(t, '${n}_sai');
      ok = true;
      await judgeIt();
      expect(app.passed(p.id), isTrue);
      expect(app.understood(p.id), isFalse, reason: 'mã đúng không tự coi là đã hiểu bài');
      await t.scrollUntilVisible(find.text('Nộp câu trả lời'), 300, scrollable: find.byType(Scrollable).at(s == desk ? 1 : 0), maxScrolls: 60);
      await snap(t, '${n}_dung');
      expect(find.textContaining('Độ phức tạp tham khảo'), findsNothing, reason: 'không lộ đáp án câu hỏi');
      final sc = find.byType(Scrollable).at(s == desk ? 1 : 0);
      Future<void> press(Finder f, double d) async {
        await t.scrollUntilVisible(f, d, scrollable: sc, maxScrolls: 60);
        await t.ensureVisible(f);
        await settle(t);
        await t.tap(f);
        await settle(t);
        expect(t.takeException(), isNull);
      }

      Finder radio(String x) => find.widgetWithText(RadioListTile<String>, x);
      final wrong = ['O(1)', 'O(2^n)'].firstWhere((x) => x != p.cx);
      await t.enterText(find.byWidgetPredicate((w) => w is TextField && w.decoration?.hintText == 'Viết câu trả lời của bạn trước khi xem gợi ý'), 'n = 1 và n = 6');
      await settle(t);
      await press(find.text('So với trường hợp biên tham khảo'), 100);
      await press(find.byType(CheckboxListTile), 100);
      await press(radio(p.idea), -100);
      await press(radio(wrong), 100);
      await press(find.text('Nộp câu trả lời'), 100);
      expect(app.understood(p.id), isFalse, reason: 'chọn sai thì chưa hoàn thành');
      await press(radio(p.cx), -100);
      await press(find.text('Nộp câu trả lời'), 100);
      expect(app.understood(p.id), isTrue);
    });
  }

  testWidgets('trễ hạn: báo khóa, chỉ đề xuất, và mở khóa khi xong hoặc thoát khẩn cấp', (t) async {
    var now = DateTime(2027, 1, 4, 5);
    final store = Store(), bank = Bank(store, null);
    await t.runAsync(bank.load);
    store.put('settings', 'main', {...base, 'focus': true, 'grace': 10});
    final app = App(store: store, bank: bank, sync: SyncService(store, isHost: true), sandbox: FakeSandbox((_) => ''), clock: () => now);
    addTearDown(app.dispose);
    app.applyPlan(app.propose());
    final before = [for (final b in app.blocks) b.id];
    final first = app.blocks.first;
    now = first.end.add(const Duration(minutes: 5));
    expect(app.lock, isNull, reason: 'còn trong thời gian cho trễ');
    now = first.end.add(const Duration(minutes: 11));
    expect(app.lock?.id, first.id);
    await open(t, app, phone);
    expect(find.textContaining('Quá hạn'), findsOneWidget);
    expect(find.textContaining('Bạn đang trễ'), findsOneWidget);
    await snap(t, '06_tre');
    expect([for (final b in app.blocks) b.id], before, reason: 'không tự đổi lịch');
    app.emergencyExit();
    expect(app.lock, isNull);
    store.delete('focus', 'exit');
    expect(app.lock, isNotNull);
    store.patch('progress', first.ref, {'self': true});
    if (first.kind == 'problem') expect(app.lock?.id, isNot(first.id));
    await t.pump();
  });
}
