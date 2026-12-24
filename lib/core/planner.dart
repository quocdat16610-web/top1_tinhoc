import 'dart:math';

import 'time.dart';

/// Khoảng thời gian nửa mở [a, b).
class Span {
  const Span(this.a, this.b, [this.label = '']);
  final DateTime a, b;
  final String label;
  int get minutes => b.difference(a).inMinutes;
  bool overlaps(Span o) => a.isBefore(o.b) && o.a.isBefore(b);
}

/// Việc cần xếp. kind: problem | lesson | quiz | guitar.
class Task {
  const Task(this.kind, this.ref, this.title, this.minutes, {this.diff = 2, this.day});
  final String kind, ref, title;
  final int minutes, diff;

  /// Ngày cố định (guitar) tính từ 0; null là tự do.
  final int? day;
}

class Block {
  Block({required this.id, required this.kind, required this.ref, required this.title, required this.start, required this.end, this.diff = 0, this.part = ''});
  final String id, kind, ref, title, part;
  final int diff;
  DateTime start, end;
  Span get span => Span(start, end, title);
  int get minutes => span.minutes;
  Map<String, dynamic> toJson() => {
    'kind': kind, 'ref': ref, 'title': title, 'part': part, 'diff': diff,
    's': start.millisecondsSinceEpoch, 'e': end.millisecondsSinceEpoch, //
  };
  static Block from(String id, Map<String, dynamic> j) => Block(
    id: id,
    kind: j['kind'] as String,
    ref: '${j['ref']}',
    title: j['title'] as String,
    part: j['part'] as String? ?? '',
    diff: j['diff'] as int? ?? 0,
    start: DateTime.fromMillisecondsSinceEpoch(j['s'] as int),
    end: DateTime.fromMillisecondsSinceEpoch(j['e'] as int),
  );
}

class PlanInput {
  PlanInput({
    required this.startDay,
    required this.days,
    required this.wake,
    required this.sleep,
    required this.freeMinutes,
    required this.busy,
    this.breakEvery = 45,
    this.breakLen = 8,
    this.buffer = 10,
  });
  final DateTime startDay;
  final int days, breakEvery, breakLen, buffer;

  /// Phút trong ngày; `sleep <= wake` nghĩa là ngủ sau nửa đêm.
  final int wake, sleep;

  /// Tổng số phút học tối đa của ngày thứ i (kể cả giờ nghỉ ngắn).
  final int Function(int i) freeMinutes;

  /// Lịch học thêm và khung giờ bận.
  final List<Span> busy;

  Span awake(int i) {
    final d = addDays(startDay, i);
    return Span(at(d, wake), at(d, sleep <= wake ? sleep + 1440 : sleep));
  }

  /// Khoảng trống thật của ngày i sau khi trừ giờ ngủ và lịch bận (đệm trước/sau).
  List<Span> free(int i, {DateTime? from}) {
    final w = awake(i);
    var out = [w];
    for (final x in busy) {
      final c = Span(x.a.subtract(Duration(minutes: buffer)), x.b.add(Duration(minutes: buffer)));
      out = [
        for (final s in out)
          if (!s.overlaps(c)) s else ...[if (s.a.isBefore(c.a)) Span(s.a, c.a), if (c.b.isBefore(s.b)) Span(c.b, s.b)],
      ];
    }
    if (from != null) out = [for (final s in out) if (s.b.isAfter(from)) Span(s.a.isBefore(from) ? from : s.a, s.b)];
    out = out.where((s) => s.minutes >= 8).toList()..sort((a, b) => a.a.compareTo(b.a));
    return out;
  }

  /// Lý do một khung giờ không hợp lệ, hoặc null nếu dùng được.
  String? conflict(Span s) {
    for (final b in busy) {
      if (b.overlaps(s)) return 'Trùng với "${b.label}" (${hm(b.a)}–${hm(b.b)})';
    }
    for (var i = -1; i <= days; i++) {
      final w = awake(i);
      if (!s.a.isBefore(w.a) && !s.b.isAfter(w.b)) return null;
    }
    return 'Nằm trong giờ ngủ';
  }
}

class Plan {
  Plan(this.blocks, this.overflow, this.capacity);
  final List<Block> blocks;

  /// Việc không xếp nổi trong thời gian còn lại.
  final List<Task> overflow;

  /// Số phút có thể dùng của từng ngày.
  final List<int> capacity;
  int get overflowMinutes => overflow.fold(0, (s, t) => s + t.minutes);
}

/// Xếp việc vào các khoảng trống thật. Không bao giờ đặt việc đè lên lịch học thêm hay giờ ngủ;
/// phần không đủ chỗ được trả về trong [Plan.overflow] thay vì ép vào lịch.
Plan makePlan(PlanInput p, List<Task> tasks, {DateTime? from, String Function()? id}) {
  var seq = 0;
  final nid = id ?? () => 'b${seq++}';
  final free = [for (var i = 0; i < p.days; i++) p.free(i, from: from)];
  final cap = [for (var i = 0; i < p.days; i++) min(max(0, p.freeMinutes(i)), free[i].fold<int>(0, (s, x) => s + x.minutes))];
  // Hiệu suất sau khi trừ nghỉ ngắn.
  final eff = p.breakEvery / (p.breakEvery + p.breakLen);

  final perDay = List.generate(p.days, (_) => <Task>[]);
  final load = List.filled(p.days, 0.0);
  for (final t in tasks.where((t) => t.day != null)) {
    if (t.day! >= 0 && t.day! < p.days && cap[t.day!] >= t.minutes) {
      perDay[t.day!].add(t);
      load[t.day!] += t.minutes;
    }
  }
  // Bài học và quiz trải đều theo thứ tự, ưu tiên các ngày đầu còn chỗ.
  final lessons = tasks.where((t) => t.day == null && t.kind != 'problem').toList();
  final openDays = [for (var i = 0; i < p.days; i++) if (cap[i] * eff - load[i] >= 20) i];
  final late = <Task>[];
  if (openDays.isEmpty) {
    late.addAll(lessons);
  } else {
    final refs = lessons.map((t) => t.ref).toSet().toList();
    for (final t in lessons) {
      final d = openDays[(refs.indexOf(t.ref) * openDays.length / refs.length).floor()];
      perDay[d].add(t);
      load[d] += t.minutes;
    }
  }
  // Mỗi mức độ khó được chia theo tỉ lệ thời gian còn lại của từng ngày, nên ngày nào cũng có dễ lẫn khó.
  final room = [for (var i = 0; i < p.days; i++) max(0.0, cap[i] * eff - load[i])];
  final total = room.fold<double>(0, (a, b) => a + b);
  final need = tasks.where((t) => t.kind == 'problem').fold<int>(0, (s, t) => s + t.minutes);
  final used = List.filled(p.days, 0.0);
  final spill = <Task>[];
  if (total <= 0) {
    spill.addAll(tasks.where((t) => t.kind == 'problem'));
  } else {
    final scale = need < total ? need / total : 1.0;
    final groups = <int, List<Task>>{};
    for (final t in tasks.where((t) => t.kind == 'problem')) {
      (groups[t.diff] ??= []).add(t);
    }
    // Khó trước để bài dài chắc chắn có chỗ, bài ngắn lấp phần còn lại.
    for (final diff in groups.keys.toList()..sort((a, b) => b - a)) {
      final g = groups[diff]!;
      final sum = g.fold<int>(0, (s, t) => s + t.minutes);
      var acc = 0.0, d = 0, edge = room[0] / total * sum;
      for (final t in g) {
        while (d < p.days - 1 && acc + t.minutes / 2 > edge) {
          edge += room[++d] / total * sum;
        }
        acc += t.minutes;
        if (used[d] + t.minutes <= room[d] * min(1.0, scale * 1.02) + 4) {
          perDay[d].add(t);
          used[d] += t.minutes;
        } else {
          spill.add(t);
        }
      }
    }
  }
  final blocks = <Block>[];
  final cursors = <List<Span>>[];
  for (var i = 0; i < p.days; i++) {
    final (b, left, rest) = _pack(p, free[i], cap[i], _order(perDay[i]), nid);
    blocks.addAll(b);
    late.addAll(left);
    cursors.add(rest);
  }
  // Vòng vét: đưa việc bị dư vào chỗ trống còn lại của bất kỳ ngày nào, ngày trống nhiều nhất trước.
  var remain = [...late.where((t) => t.day == null), ...spill]..sort((a, b) => a.kind == b.kind ? a.minutes - b.minutes : (a.kind == 'problem' ? 1 : -1));
  final overflow = <Task>[...late.where((t) => t.day != null)];
  final spent = List.filled(p.days, 0);
  for (final b in blocks) {
    spent[_dayIndex(p, b.start)] += b.minutes;
  }
  for (final t in remain) {
    final order = List.generate(p.days, (i) => i)..sort((a, b) => (cap[b] - spent[b]) - (cap[a] - spent[a]));
    var ok = false;
    for (final i in order) {
      if (cap[i] - spent[i] < t.minutes) break;
      final k = cursors[i].indexWhere((s) => s.minutes >= t.minutes + 5);
      if (k < 0) continue;
      final s = cursors[i][k], a = s.a.add(const Duration(minutes: 5)), e = a.add(Duration(minutes: t.minutes));
      blocks.add(Block(id: nid(), kind: t.kind, ref: t.ref, title: t.title, diff: t.diff, start: a, end: e));
      cursors[i][k] = Span(e, s.b);
      spent[i] += t.minutes;
      ok = true;
      break;
    }
    if (!ok) overflow.add(t);
  }
  blocks.sort((a, b) => a.start.compareTo(b.start));
  return Plan(blocks, overflow, cap);
}

int _dayIndex(PlanInput p, DateTime t) {
  for (var i = 0; i < p.days; i++) {
    final w = p.awake(i);
    if (!t.isBefore(w.a) && t.isBefore(w.b)) return i;
  }
  return -1;
}

/// Khởi động bằng bài học và một bài dễ, bài khó khi còn tỉnh táo, cuối buổi là bài nhẹ và guitar.
List<Task> _order(List<Task> ts) {
  final lesson = ts.where((t) => t.kind == 'lesson').toList(), quiz = ts.where((t) => t.kind == 'quiz').toList();
  final guitar = ts.where((t) => t.kind == 'guitar').toList();
  final pr = ts.where((t) => t.kind == 'problem').toList()..sort((a, b) => a.diff != b.diff ? b.diff - a.diff : int.tryParse(a.ref)?.compareTo(int.tryParse(b.ref) ?? 0) ?? 0);
  final warm = pr.length > 3 ? [pr.removeLast()] : <Task>[];
  final mid = pr.length ~/ 2;
  return [...lesson, ...warm, ...quiz, ...pr.take(mid), ...guitar, ...pr.skip(mid)];
}

(List<Block>, List<Task>, List<Span>) _pack(PlanInput p, List<Span> free, int cap, List<Task> queue, String Function() nid) {
  final out = <Block>[], rest = <Span>[];
  final q = [...queue];
  final longest = free.fold<int>(0, (m, s) => max(m, s.minutes));
  // Việc dài hơn mọi khoảng trống trong ngày thì tách làm nhiều phần.
  for (var i = 0; i < q.length; i++) {
    final t = q[i];
    if (t.kind != 'guitar' && t.minutes > longest && longest >= 20) {
      final n = (t.minutes / longest).ceil(), len = (t.minutes / n).ceil();
      q.replaceRange(i, i + 1, [for (var k = 0; k < n; k++) Task(t.kind, t.ref, '${t.title}\u0000${k + 1}/$n', len, diff: t.diff)]);
      i += n - 1;
    }
  }
  var budget = cap;
  for (final s in free) {
    var cur = s.a, run = 0;
    while (q.isNotEmpty && budget > 0) {
      final brk = run >= p.breakEvery ? p.breakLen : 0;
      final left = min(s.b.difference(cur).inMinutes, budget) - brk;
      final k = q.indexWhere((t) => t.minutes <= left);
      if (k < 0) break;
      if (brk > 0) {
        final e = cur.add(Duration(minutes: brk));
        out.add(Block(id: nid(), kind: 'break', ref: '', title: 'Nghỉ ngắn', start: cur, end: e));
        cur = e;
        run = 0;
        budget -= brk;
      }
      final t = q.removeAt(k), e = cur.add(Duration(minutes: t.minutes)), tp = t.title.split('\u0000');
      out.add(Block(id: nid(), kind: t.kind, ref: t.ref, title: tp[0], part: tp.length > 1 ? tp[1] : '', diff: t.diff, start: cur, end: e));
      cur = e;
      run += t.minutes;
      budget -= t.minutes;
    }
    rest.add(Span(cur, s.b));
  }
  return (out, q, rest);
}
