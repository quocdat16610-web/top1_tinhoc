import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:path/path.dart' as p;

import 'checkers.dart';
import 'store.dart';

class TestCase {
  const TestCase(this.input, this.expected, {this.sample = false, this.custom = false});
  final String input, expected;
  final bool sample, custom;
  Rec toJson() => {'i': input, 'o': expected, 's': sample, 'c': custom};
  static TestCase from(Map j) => TestCase(j['i'] as String, j['o'] as String, sample: j['s'] == true, custom: j['c'] == true);
}

/// Bài tập sau khi đã áp các chỉnh sửa của người dùng.
class Problem {
  Problem(this.id, this._b, this._o);
  final String id;
  final Rec _b;
  final Rec _o;
  bool get custom => id.startsWith('c');
  T _g<T>(String k, T d) => (_o[k] ?? _b[k] ?? d) as T;
  String get title => _g('title', 'Bài chưa đặt tên');
  int get page => _g('page', 0);
  int get diff => _g('diff', 2);
  String get tag => _g('tag', 'Khác');
  String get cx => _g('cx', '');
  String get idea => _g('idea', '');
  String get edge => _g('edge', '');
  String get cons => _g('cons', '');
  String get note => _g('note', '');
  String get checker => _g('checker', 'tokens');
  int get nTests => _b['nTests'] as int? ?? 0;
  int get minutes => _o['minutes'] as int? ?? defaultMinutes[diff] ?? 15;

  /// Giới hạn thời gian (ms) do người dùng đặt; sách không ghi nên mặc định null.
  int? get timeLimit => _o['tl'] as int?;
  int? get memLimit => _o['ml'] as int?;
  String? get statement => _o['statement'] as String?;
  bool get needsReview => _o['review'] == true;
  List<TestCase> get customTests => [for (final t in _o['tests'] as List? ?? const []) TestCase.from(t as Map)];
  String get label => custom ? title : 'Bài $id: $title';
}

const defaultMinutes = {1: 8, 2: 14, 3: 22, 4: 35, 5: 50};
const diffName = {1: 'Rất dễ', 2: 'Dễ', 3: 'Vừa', 4: 'Khó', 5: 'Rất khó'};

/// Kho bài tập: chỉ mục đi kèm ứng dụng + "gói đề" (văn bản và ảnh trang sách) do người dùng nhập.
class Bank {
  Bank(this.store, this.packDir);
  final Store store;
  final Directory? packDir;
  final Map<String, Rec> _base = {};
  Rec _pack = {};
  int rev = 0;

  static Rec _gz(ByteData d) => {'v': jsonDecode(utf8.decode(gzip.decode(d.buffer.asUint8List(d.offsetInBytes, d.lengthInBytes))))};

  Future<void> load() async {
    final l = _gz(await rootBundle.load('assets/bank/index.json.gz'))['v'] as List;
    for (final e in l) {
      _base['${(e as Map)['id']}'] = Rec.from(e);
    }
    await _loadPack();
  }

  Future<void> _loadPack() async {
    final d = packDir;
    if (d == null) return;
    final f = File(p.join(d.path, 'goi_de.json'));
    if (await f.exists()) {
      try {
        _pack = jsonDecode(await f.readAsString()) as Rec;
      } catch (_) {
        _pack = {};
      }
    }
    rev++;
  }

  bool get hasPack => _pack['problems'] is Map;
  int get packCount => (_pack['problems'] as Map?)?.length ?? 0;

  Problem? find(String id) {
    final o = store.get('problem', id);
    final b = _base[id];
    if (b == null && o == null) return null;
    return Problem(id, b ?? const {}, o ?? const {});
  }

  List<Problem> get all {
    final ids = [..._base.keys, ...store.all('problem').map((e) => e.key).where((k) => !_base.containsKey(k))];
    return [for (final id in ids) if (store.get('problem', id)?['hidden'] != true) find(id)!];
  }

  /// Văn bản đề: bản người dùng sửa, nếu không có thì bản OCR trong gói đề.
  String? statement(Problem x) => x.statement ?? ((_pack['problems'] as Map?)?[x.id] as Map?)?['text'] as String?;
  List<File> images(Problem x) => [
    if (packDir != null)
      for (final n in ((_pack['problems'] as Map?)?[x.id] as Map?)?['images'] as List? ?? const []) File(p.join(packDir!.path, p.basename('$n'))),
  ];

  /// Ví dụ + ca biên + ca ngẫu nhiên + ca người dùng thêm.
  Future<List<TestCase>> tests(Problem x) async {
    final out = <TestCase>[];
    if (_base.containsKey(x.id)) {
      final j = _gz(await rootBundle.load('assets/bank/t/${x.id.padLeft(3, '0')}.json.gz'))['v'] as Map;
      for (final (k, s) in [('samples', true), ('tests', false)]) {
        for (final t in j[k] as List) {
          out.add(TestCase((t as List)[0] as String, t[1] as String, sample: s));
        }
      }
    }
    return [...out, ...x.customTests];
  }

  bool accepts(Problem x, TestCase t, String out) => check(t.custom ? 'tokens' : x.checker, t.input, t.expected, out);

  /// Nhập gói đề (.zip). Chỉ nhận goi_de.json và ảnh; không thực thi gì trong gói.
  Future<int> importPack(Uint8List bytes) async {
    final d = packDir!;
    final z = ZipDecoder().decodeBytes(bytes);
    final j = z.files.where((f) => p.posix.basename(f.name) == 'goi_de.json').firstOrNull;
    if (j == null) throw const FormatException('Tệp zip không có goi_de.json, không phải gói đề hợp lệ.');
    final json = jsonDecode(utf8.decode(j.content as List<int>)) as Rec;
    if (json['problems'] is! Map) throw const FormatException('goi_de.json sai cấu trúc.');
    await d.create(recursive: true);
    var total = 0;
    for (final f in z.files) {
      final name = p.posix.basename(f.name.replaceAll('\\', '/'));
      if (!f.isFile || !RegExp(r'^[\w-]+\.(webp|png|jpg)$').hasMatch(name)) continue;
      total += f.size;
      if (total > 300 << 20) throw const FormatException('Gói đề quá lớn.');
      await File(p.join(d.path, name)).writeAsBytes(f.content as List<int>);
    }
    await File(p.join(d.path, 'goi_de.json')).writeAsString(jsonEncode(json));
    await _loadPack();
    return packCount;
  }
}
