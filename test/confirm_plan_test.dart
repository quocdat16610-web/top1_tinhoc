import 'package:flutter_test/flutter_test.dart';
import 'package:hoctap13/core/app.dart';
import 'package:hoctap13/core/bank.dart';
import 'package:hoctap13/core/judge.dart';
import 'package:hoctap13/core/store.dart';
import 'package:hoctap13/core/sync.dart';
import 'package:hoctap13/main.dart';
import 'package:material_ui/material_ui.dart';

const base = {'start': '2026-12-25', 'days': 13, 'wake': '06:00', 'sleep': '23:00', 'free': 600};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late DateTime t;
  Future<App> make([Map<String, dynamic> more = const {}]) async {
    final s = Store(), b = Bank(s, null);
    await b.load();
    s.put('settings', 'main', {...base, ...more});
    return App(store: s, bank: b, sync: SyncService(s, isHost: true), sandbox: NoSandbox(), clock: () => t);
  }

  test('làm xong sớm vài bài rồi xác nhận lịch mới: hết cảnh báo, tiến độ còn nguyên', () async {
    t = DateTime(2026, 12, 25, 14);
    final a = await make();
    a.applyPlan(a.propose());
    final early = [for (final b in a.blocks.where((b) => b.kind == 'problem').skip(20).take(8)) b.ref];
    for (final r in early) {
      a.store.put('progress', r, {'ac': true});
    }
    t = DateTime(2026, 12, 26, 9);
    expect(a.lateBlocks, isNotEmpty);
    final p = a.propose();
    var n = 0;
    a.addListener(() => n++);
    a.applyPlan(p);
    expect(n, 1, reason: 'mỗi lần báo là tính lại cả lịch: báo hàng trăm lần làm điện thoại đứng nhiều giây');
    expect((a.lateBlocks.length, a.conflicts.length), (0, 0));
    final l = a.blocks;
    for (var i = 1; i < l.length; i++) {
      expect(l[i].span.overlaps(l[i - 1].span), isFalse, reason: '${l[i].title} đè lên ${l[i - 1].title}');
    }
    expect({for (final b in p.blocks) b.id}.difference({for (final b in l) b.id}), isEmpty);
    expect(early.every(a.problemDone), isTrue);
    a.dispose();
  });

  test('đề xuất trống thì nói rõ lý do', () async {
    t = DateTime(2027, 1, 20, 9);
    final a = await make();
    expect(a.propose().blocks, isEmpty);
    expect(a.emptyPlanReason(), contains('đã kết thúc'));
    a.extendPlan(7);
    expect(a.propose().blocks, isNotEmpty);
    t = DateTime(2026, 12, 25, 9);
    final b = await make({'free': 0});
    expect(b.propose().blocks, isEmpty);
    expect(b.emptyPlanReason(), contains('0 phút'));
    a.dispose();
    b.dispose();
  });

  testWidgets('hết 13 ngày: thêm ngày ngay tại chỗ rồi xác nhận được, kể cả chữ to trên màn nhỏ', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    tester.view.physicalSize = const Size(360, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    t = DateTime(2027, 1, 20, 9);
    final a = (await tester.runAsync(make))!;
    await tester.pumpWidget(StudyApp(a));
    await tester.tap(find.text('Xem đề xuất').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('Chưa xác nhận được'), findsOneWidget);
    await tester.tap(find.text('Thêm 7 ngày rồi xếp lại'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Xác nhận lịch này'));
    await tester.pumpAndSettle();
    expect(a.blocks, isNotEmpty);
    expect(find.text('Đã lưu lịch mới.'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(() async => a.dispose());
  });
}
