import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

typedef Rec = Map<String, dynamic>;

/// Kho dữ liệu cục bộ: bảng -> id -> bản ghi. Mỗi bản ghi có `u` (thời điểm sửa, ms)
/// và `x` (đã xóa) để hai thiết bị gộp theo quy tắc "bản sửa sau thắng".
class Store extends ChangeNotifier {
  Store([this.file]);
  final File? file;
  final Map<String, Map<String, Rec>> _t = {};
  Timer? _timer;
  Future<void> _writing = Future.value();
  String? loadWarning;

  /// Gọi khi máy này tự sửa dữ liệu (không gọi khi gộp từ xa).
  void Function(String table, String id, Rec rec)? onLocalChange;

  /// Các bảng không bao giờ rời khỏi máy.
  static const localOnly = {'local'};

  /// Các bảng chỉ đồng bộ khi người dùng bật.
  static const optIn = {'source', 'note'};

  Future<void> load() async {
    final f = file;
    if (f == null) return;
    for (final c in [f, File('${f.path}.bak')]) {
      if (!await c.exists()) continue;
      try {
        _read(jsonDecode(await c.readAsString()) as Rec);
        if (c != f) loadWarning = 'Tệp dữ liệu chính bị hỏng, đã khôi phục từ bản dự phòng.';
        return;
      } catch (_) {
        try {
          await c.copy('${c.path}.hong');
        } catch (_) {}
        loadWarning = 'Không đọc được tệp dữ liệu. Bản hỏng được giữ lại với đuôi ".hong".';
      }
    }
  }

  void _read(Rec j) {
    _t.clear();
    (j['t'] as Map).forEach((k, v) => _t['$k'] = (v as Map).map((i, r) => MapEntry('$i', Rec.from(r as Map))));
  }

  Rec toJson() => {'v': 1, 't': _t};

  Iterable<MapEntry<String, Rec>> all(String table) => (_t[table] ?? const <String, Rec>{}).entries.where((e) => e.value['x'] != true);
  Rec? get(String table, String id) {
    final r = _t[table]?[id];
    return r == null || r['x'] == true ? null : r;
  }

  void put(String table, String id, Rec v) {
    final old = _t[table]?[id]?['u'] as int? ?? 0;
    final now = DateTime.now().millisecondsSinceEpoch;
    final r = {...v, 'u': now > old ? now : old + 1}..remove('x');
    _set(table, id, r);
  }

  /// Sửa một phần bản ghi.
  void patch(String table, String id, Rec v) => put(table, id, {...?get(table, id), ...v});

  void delete(String table, String id) {
    final old = _t[table]?[id];
    if (old == null || old['x'] == true) return;
    final now = DateTime.now().millisecondsSinceEpoch, u = old['u'] as int? ?? 0;
    _set(table, id, {'u': now > u ? now : u + 1, 'x': true});
  }

  void _set(String table, String id, Rec r) {
    (_t[table] ??= {})[id] = r;
    if (!localOnly.contains(table)) onLocalChange?.call(table, id, r);
    _changed();
  }

  bool shouldSync(String table) => !localOnly.contains(table) && (!optIn.contains(table) || get('settings', 'main')?['syncSource'] == true);

  Rec export() => {for (final e in _t.entries) if (shouldSync(e.key)) e.key: e.value};

  /// Các bảng tạo nên lịch: khi ghép hai máy lần đầu phải lấy trọn của một máy, không trộn.
  static const schedule = {'settings', 'class', 'off', 'block'};
  Rec exportSchedule() => {for (final t in schedule) t: {for (final e in all(t)) e.key: e.value}};

  /// Dùng trọn lịch [keep]; mọi bản ghi lịch khác (ở máy này hoặc trong [drop]) bị xóa ở cả hai máy.
  void adoptSchedule(Rec keep, Rec drop) {
    var u = DateTime.now().millisecondsSinceEpoch;
    for (final src in [keep, drop, _t]) {
      for (final t in schedule) {
        for (final r in (src[t] as Map? ?? const {}).values) {
          final x = (r as Map)['u'];
          if (x is int && x >= u) u = x + 1;
        }
      }
    }
    for (final t in schedule) {
      final k = keep[t] as Map? ?? const {};
      final ids = {...k.keys, ...(drop[t] as Map? ?? const {}).keys, ...?_t[t]?.keys};
      _t[t] = {
        for (final id in ids)
          '$id': k[id] is Map && (k[id] as Map)['x'] != true ? {...Rec.from(k[id] as Map), 'u': u} : {'u': u, 'x': true},
      };
    }
    _changed();
  }

  /// Gộp dữ liệu từ thiết bị đã ghép nối. Trả về số bản ghi thay đổi.
  int merge(Rec remote) {
    var n = 0;
    final limit = DateTime.now().add(const Duration(days: 1)).millisecondsSinceEpoch;
    remote.forEach((table, recs) {
      if (recs is! Map || localOnly.contains(table) || !shouldSync(table)) return;
      recs.forEach((id, r) {
        if (r is! Map || r['u'] is! int || (r['u'] as int) > limit) return;
        final mine = _t[table]?['$id'];
        final a = mine?['u'] as int? ?? -1, b = r['u'] as int;
        // Cùng thời điểm: so nội dung để hai máy luôn chọn giống nhau.
        if (b > a || (b == a && jsonEncode(r).compareTo(jsonEncode(mine)) > 0)) {
          (_t[table] ??= {})['$id'] = Rec.from(r);
          n++;
        }
      });
    });
    if (n > 0) _changed();
    return n;
  }

  int _batch = 0;
  bool _dirty = false;

  /// Gộp nhiều lần sửa thành một lần báo thay đổi (xác nhận lịch sửa hàng trăm khung).
  void batch(void Function() f) {
    _batch++;
    try {
      f();
    } finally {
      if (--_batch == 0 && _dirty) {
        _dirty = false;
        _changed();
      }
    }
  }

  void _changed() {
    if (_batch > 0) {
      _dirty = true;
      return;
    }
    notifyListeners();
    if (file == null) return;
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 300), flush);
  }

  Future<void> flush() {
    _timer?.cancel();
    final f = file;
    if (f == null) return Future.value();
    final s = jsonEncode(toJson());
    return _writing = _writing.then((_) async {
      try {
        await f.parent.create(recursive: true);
        final tmp = File('${f.path}.tmp');
        await tmp.writeAsString(s, flush: true);
        if (await f.exists()) await f.copy('${f.path}.bak');
        await tmp.rename(f.path);
      } catch (e) {
        loadWarning = 'Không lưu được dữ liệu: $e';
        notifyListeners();
      }
    });
  }

  Future<void> importAll(String json) async {
    _read(jsonDecode(json) as Rec);
    _changed();
  }
}

String newId() => '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}${(_seq++).toRadixString(36)}';
int _seq = 0;
