import 'dart:math';

import 'planner.dart';

/// Một mốc hạn: nếu tới [at] mà việc chưa xong thì khóa, muộn nhất tới [until] phải tự mở.
class Deadline {
  const Deadline(this.id, this.title, this.at, this.until);
  final String id, title;
  final DateTime at, until;
  Map<String, Object?> toJson() => {'id': id, 'title': title, 'at': at.millisecondsSinceEpoch, 'until': until.millisecondsSinceEpoch};
}

/// Tính các mốc hạn từ lịch đã xác nhận. Hai thiết bị cùng tính từ một lịch đã đồng bộ nên
/// vẫn khóa/mở giống nhau kể cả khi tạm thời mất mạng.
List<Deadline> deadlines({
  required Iterable<Block> blocks,
  required bool Function(Block) done,
  required DateTime now,
  required int graceMinutes,
  required int maxHours,
  required DateTime Function(DateTime) nextSleep,
  DateTime? exitedUntil,
}) {
  final out = <Deadline>[];
  for (final b in blocks) {
    if (b.kind == 'break' || done(b)) continue;
    final at = b.end.add(Duration(minutes: graceMinutes));
    final cap = at.add(Duration(hours: min(max(maxHours, 1), 12)));
    final sleep = nextSleep(b.start);
    final until = cap.isBefore(sleep) ? cap : sleep;
    if (!until.isAfter(at) || !until.isAfter(now) || at.difference(now).inHours > 48) continue;
    if (exitedUntil != null && at.isBefore(exitedUntil)) {
      // Đã thoát khẩn cấp: bỏ qua các mốc nằm trong khoảng tạm dừng.
      if (!until.isAfter(exitedUntil)) continue;
      out.add(Deadline(b.id, b.title, exitedUntil, until));
      continue;
    }
    out.add(Deadline(b.id, b.title, at, until));
  }
  return out..sort((a, b) => a.at.compareTo(b.at));
}

Deadline? activeLock(List<Deadline> ds, DateTime now) => ds.where((d) => !d.at.isAfter(now) && d.until.isAfter(now)).firstOrNull;

/// Theo dõi cuộc gọi đến ở cả hai máy. Chỉ cuộc gọi đến mới tạm mở khóa.
class CallGate {
  bool _local = false, _remote = false;
  DateTime? _remoteLostAt;

  /// Mất mạng giữa cuộc gọi ở máy kia: giữ tạm mở tối đa chừng này rồi khóa lại.
  static const lostLimit = Duration(minutes: 10);

  /// state: ringing | active | idle. Cuộc gọi đi (active không qua ringing) không mở khóa.
  bool _next(bool cur, String s) => switch (s) {
    'ringing' => true,
    'active' => cur,
    _ => false,
  };
  void local(String s) => _local = _next(_local, s);
  void remote(String s) {
    _remote = _next(_remote, s);
    _remoteLostAt = null;
  }

  void lost(DateTime now) {
    if (_remote) _remoteLostAt = now;
  }

  bool get localActive => _local;
  bool suspended(DateTime now) {
    if (_remoteLostAt != null && now.difference(_remoteLostAt!) > lostLimit) {
      _remote = false;
      _remoteLostAt = null;
    }
    return _local || _remote;
  }
}
