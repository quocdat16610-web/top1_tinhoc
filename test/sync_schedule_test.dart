import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hoctap13/core/app.dart';
import 'package:hoctap13/core/bank.dart';
import 'package:hoctap13/core/judge.dart';
import 'package:hoctap13/core/store.dart';
import 'package:hoctap13/core/sync.dart';
import 'package:hoctap13/ui/onboarding.dart';
import 'package:hoctap13/ui/settings.dart';
import 'package:hoctap13/ui/shell.dart';
import 'package:hoctap13/main.dart';
import 'package:material_ui/material_ui.dart';

var _port = 48100;

/// Hai máy với dữ liệu riêng, nối thật qua mạng nội bộ của máy thử.
class Pair {
  Pair() : port = _port++ {
    pc = SyncService(a, isHost: true, port: port);
    phone = SyncService(b, isHost: false, port: port);
  }
  final int port;
  final a = Store(), b = Store();
  late final SyncService pc, phone;
  final code = newPairCode();
  Future<void> join() async {
    await pc.pair(code);
    await phone.pair(code, address: '127.0.0.1');
  }

  Future<void> close() async {
    await phone.stop();
    await pc.stop();
  }
}

Future<void> until(bool Function() f, [String? why]) async {
  for (var i = 0; i < 100 && !f(); i++) {
    await Future<void>.delayed(const Duration(milliseconds: 50));
  }
  expect(f(), isTrue, reason: why);
}

void plan(Store s, String n, {String start = '2027-01-04'}) {
  s.put('settings', 'main', {'start': start, 'free': 240});
  s.put('class', 'lop$n', {'date': start, 'from': '17:00', 'to': '19:00', 'name': 'Lớp $n'});
  for (var i = 0; i < 3; i++) {
    s.put('block', '$n$i', {'kind': 'problem', 'ref': '$i', 'title': '$n$i', 's': 1000 * i, 'e': 1000 * i + 500});
  }
}

Set<String> ids(Store s, String t) => {for (final e in s.all(t)) e.key};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => HttpOverrides.global = null);

  test('điện thoại mới nhận trọn lịch máy tính, sau đó sửa máy nào máy kia cũng đổi', () async {
    final p = Pair();
    plan(p.a, 'pc');
    await p.join();
    await until(() => ids(p.b, 'block').length == 3 && !p.phone.held && !p.pc.held);
    expect(p.b.get('settings', 'main')!['start'], '2027-01-04');
    expect(ids(p.b, 'class'), {'loppc'});
    p.a.put('class', 'x', {'name': 'Hóa'});
    await until(() => p.b.get('class', 'x') != null);
    p.b.delete('block', 'pc0');
    p.b.patch('settings', 'main', {'free': 300});
    p.a.batch(() {
      for (var i = 0; i < 300; i++) {
        p.a.put('block', 'n$i', {'title': '$i'});
      }
    });
    await until(() => ids(p.b, 'block').where((x) => x.startsWith('n')).length == 300);
    await until(() => p.a.get('block', 'pc0') == null && p.a.get('settings', 'main')!['free'] == 300);
    await p.close();
  });

  test('máy tính mới nhận lịch của điện thoại', () async {
    final p = Pair();
    plan(p.b, 'dt');
    await p.join();
    await until(() => ids(p.a, 'block').length == 3 && !p.pc.held);
    await p.close();
  });

  test('hai bên chưa có lịch: thiết lập sau khi ghép vẫn sang máy kia', () async {
    final p = Pair();
    await p.join();
    await until(() => !p.pc.held && !p.phone.held);
    plan(p.a, 'pc');
    await until(() => ids(p.b, 'block').length == 3);
    await p.close();
  });

  for (final theirs in [true, false]) {
    test('cả hai đã có lịch: không trộn, hỏi rồi mới dùng lịch ${theirs ? 'máy tính' : 'điện thoại'}', () async {
      final p = Pair();
      plan(p.a, 'pc');
      plan(p.b, 'dt', start: '2027-01-05');
      p.a.put('progress', '1', {'ac': true});
      p.b.put('progress', '2', {'ac': true});
      await p.join();
      await until(() => p.phone.otherSchedule != null);
      await until(() => p.a.get('progress', '2') != null && p.b.get('progress', '1') != null, 'tiến độ gộp từ cả hai');
      expect(ids(p.a, 'block'), {'pc0', 'pc1', 'pc2'}, reason: 'chưa chọn thì chưa đổi');
      expect(ids(p.b, 'block'), {'dt0', 'dt1', 'dt2'});
      p.phone.chooseSchedule(theirs: theirs);
      final n = theirs ? 'pc' : 'dt';
      await until(() => !p.pc.held && !p.phone.held);
      for (final s in [p.a, p.b]) {
        expect(ids(s, 'block'), {'${n}0', '${n}1', '${n}2'});
        expect(ids(s, 'class'), {'lop$n'});
        expect(s.get('settings', 'main')!['start'], theirs ? '2027-01-04' : '2027-01-05');
      }
      // Kết nối lại thì không hỏi nữa, và thay đổi lúc mất mạng vẫn sang.
      await p.phone.stop();
      await until(() => !p.pc.connected);
      p.b.put('class', 'moi', {'name': 'Lý'});
      await p.phone.start();
      await until(() => p.a.get('class', 'moi') != null);
      expect(p.phone.otherSchedule, isNull);
      await p.close();
    });
  }

  test('đã đồng bộ từ bản cũ thì không hỏi thừa', () async {
    final p = Pair();
    plan(p.a, 'x');
    plan(p.b, 'x');
    await p.join();
    await until(() => !p.pc.held && !p.phone.held);
    expect(ids(p.a, 'block').length, 3);
    await p.close();
  });

  testWidgets('ghép nối ngay ở màn hình thiết lập thì vào thẳng lịch', (t) async {
    t.view.physicalSize = const Size(400, 850);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final p = Pair(), bank = Bank(p.b, null);
    plan(p.a, 'pc');
    await t.runAsync(() async {
      await bank.load();
      await p.pc.pair(p.code);
    });
    final app = App(store: p.b, bank: bank, sync: p.phone, sandbox: NoSandbox(), clock: () => DateTime(2027, 1, 4, 8));
    await t.pumpWidget(StudyApp(app));
    await t.pump();
    await t.tap(find.text('Ghép nối và lấy lịch'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).at(0), p.code);
    await t.enterText(find.byType(TextField).at(1), '127.0.0.1');
    await t.pump();
    await t.runAsync(() async {
      await t.tap(find.widgetWithText(FilledButton, 'Ghép nối'));
      for (var i = 0; i < 60 && (p.phone.held || !app.ready); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
    });
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
    expect(app.ready, isTrue);
    expect(find.byType(Onboarding), findsNothing);
    expect(find.byType(PairSettings), findsNothing);
    expect(find.byType(Shell), findsOneWidget);
    await t.runAsync(p.close);
    await t.pumpWidget(const SizedBox());
    app.dispose();
  });
}
