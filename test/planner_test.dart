import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:hoctap13/core/bank.dart';
import 'package:hoctap13/core/focus.dart';
import 'package:hoctap13/core/planner.dart';
import 'package:hoctap13/core/time.dart';

List<Task> all() => [
  for (var i = 0; i < 13; i++) Task('guitar', 'd$i', 'Guitar', 15, day: i),
  for (var i = 0; i < 13; i++) ...[Task('lesson', 'L$i', 'Bài học', 25), Task('quiz', 'L$i', 'Quiz', 8)],
  for (var i = 1; i <= 200; i++)
    if (i <= 57) Task('problem', '$i', 'b$i', defaultMinutes[1]!, diff: 1) else if (i <= 141) Task('problem', '$i', 'b$i', defaultMinutes[2]!, diff: 2) else if (i <= 194) Task('problem', '$i', 'b$i', defaultMinutes[3]!, diff: 3) else Task('problem', '$i', 'b$i', defaultMinutes[4]!, diff: 4),
];
final d0 = DateTime(2026, 12, 25);
void valid(PlanInput p, Plan r) {
  for (final b in r.blocks) {
    expect(p.conflict(b.span), isNull, reason: '${b.title} ${b.start}');
    expect(b.minutes, greaterThan(0));
  }
  for (var i = 1; i < r.blocks.length; i++) {
    expect(r.blocks[i].start.isBefore(r.blocks[i - 1].end), isFalse, reason: '${r.blocks[i - 1].title}/${r.blocks[i].title} chồng nhau');
  }
}

void main() {
  test('đủ thời gian: xếp hết 200 bài, không đè lịch, cân bằng', () {
    final p = PlanInput(startDay: d0, days: 13, wake: 360, sleep: 1380, freeMinutes: (_) => 420, busy: [
      for (var i = 0; i < 13; i += 2) Span(at(addDays(d0, i), 17 * 60 + 30), at(addDays(d0, i), 19 * 60 + 30), 'Toán'),
    ]);
    final r = makePlan(p, all());
    valid(p, r);
    expect(r.overflow, isEmpty);
    expect(r.blocks.where((b) => b.kind == 'problem').map((b) => b.ref).toSet().length, 200);
    final load = [for (var i = 0; i < 13; i++) r.blocks.where((b) => dayOf(b.start) == addDays(d0, i)).fold<int>(0, (s, b) => s + b.minutes)];
    expect(load.reduce(max) - load.reduce(min), lessThan(75), reason: '$load');
    for (final x in load) {
      expect(x, lessThanOrEqualTo(420));
    }
    expect(r.blocks.any((b) => b.kind == 'break'), isTrue);
    for (var i = 0; i < 13; i++) {
      final ds = r.blocks.where((b) => b.kind == 'problem' && dayOf(b.start) == addDays(d0, i)).map((b) => b.diff).toSet();
      expect(ds.length, greaterThanOrEqualTo(3), reason: 'ngày $i chỉ có mức $ds');
    }
  });
  test('thiếu thời gian: báo phần dư, không nhồi quá giới hạn', () {
    final p = PlanInput(startDay: d0, days: 13, wake: 360, sleep: 1380, freeMinutes: (i) => i == 3 ? 0 : 120, busy: const []);
    final r = makePlan(p, all());
    valid(p, r);
    expect(r.overflow, isNotEmpty);
    expect(r.blocks.where((b) => dayOf(b.start) == addDays(d0, 3)), isEmpty);
    final n = r.blocks.where((b) => b.kind == 'problem').length + r.overflow.where((t) => t.kind == 'problem').length;
    expect(n, 200);
  });
  test('ngẫu nhiên: không bao giờ đè lịch bận, giờ ngủ hay chồng nhau', () {
    final rnd = Random(7);
    for (var k = 0; k < 150; k++) {
      final wake = 300 + rnd.nextInt(180), sleep = (1260 + rnd.nextInt(300)) % 1440;
      final busy = [for (var j = 0; j < rnd.nextInt(30); j++) () {
        final s = at(addDays(d0, rnd.nextInt(13)), rnd.nextInt(1440));
        return Span(s, s.add(Duration(minutes: 20 + rnd.nextInt(300))), 'b$j');
      }()];
      final p = PlanInput(startDay: d0, days: 13, wake: wake, sleep: sleep, freeMinutes: (i) => 30 + (i * 97 + k * 31) % 700, busy: busy);
      final from = k.isEven ? null : at(addDays(d0, rnd.nextInt(12)), rnd.nextInt(1440));
      final r = makePlan(p, all(), from: from);
      valid(p, r);
      if (from != null) expect(r.blocks.every((b) => !b.start.isBefore(from)), isTrue);
      for (var i = 0; i < 13; i++) {
        final w = p.awake(i);
        final t = r.blocks.where((b) => !b.start.isBefore(w.a) && b.start.isBefore(w.b)).fold<int>(0, (s, b) => s + b.minutes);
        expect(t, lessThanOrEqualTo(p.freeMinutes(i)));
      }
      final got = {for (final b in r.blocks) if (b.kind == 'problem') b.ref, for (final t in r.overflow) if (t.kind == 'problem') t.ref};
      expect(got.length, 200);
    }
  });
  test('khoảng trống ngắn: việc dài được tách phần', () {
    final p = PlanInput(startDay: d0, days: 2, wake: 360, sleep: 405, freeMinutes: (_) => 300, busy: const []);
    final r = makePlan(p, const [Task('problem', '1', 'Khó', 70, diff: 4)]);
    valid(p, r);
  });

  group('khóa', () {
    final b = Block(id: 'a', kind: 'problem', ref: '1', title: 'Bài 1', start: at(d0, 600), end: at(d0, 620));
    List<Deadline> f(DateTime now, {bool done = false, DateTime? exit}) => deadlines(blocks: [b], done: (_) => done, now: now, graceMinutes: 10, maxHours: 3, nextSleep: (_) => at(d0, 1380), exitedUntil: exit);
    test('đúng hạn, tự mở, xong thì mở', () {
      expect(activeLock(f(at(d0, 629)), at(d0, 629)), isNull);
      expect(activeLock(f(at(d0, 630)), at(d0, 630))?.title, 'Bài 1');
      expect(activeLock(f(at(d0, 630), done: true), at(d0, 630)), isNull);
      expect(activeLock(f(at(d0, 811)), at(d0, 811)), isNull);
    });
    test('không kéo qua giờ ngủ', () {
      final l = deadlines(blocks: [Block(id: 'z', kind: 'quiz', ref: 'L', title: 'q', start: at(d0, 1300), end: at(d0, 1320))], done: (_) => false, now: at(d0, 1300), graceMinutes: 0, maxHours: 9, nextSleep: (_) => at(d0, 1380));
      expect(l.single.until, at(d0, 1380));
    });
    test('thoát khẩn cấp tạm dừng rồi khóa lại nếu còn hạn', () {
      expect(activeLock(f(at(d0, 640), exit: at(d0, 700)), at(d0, 640)), isNull);
      expect(activeLock(f(at(d0, 701), exit: at(d0, 700)), at(d0, 701)), isNotNull);
    });
    test('chỉ cuộc gọi đến mới tạm mở', () {
      final g = CallGate(), n = at(d0, 0);
      g.local('active');
      expect(g.suspended(n), isFalse, reason: 'cuộc gọi đi');
      g.local('idle');
      g.remote('ringing');
      g.remote('active');
      expect(g.suspended(n), isTrue);
      g.remote('idle');
      expect(g.suspended(n), isFalse);
      g.remote('ringing');
      g.lost(n);
      expect(g.suspended(n.add(const Duration(minutes: 9))), isTrue);
      expect(g.suspended(n.add(const Duration(minutes: 11))), isFalse);
    });
  });
}
