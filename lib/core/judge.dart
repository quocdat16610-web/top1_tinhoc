import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import 'bank.dart';

enum Verdict { ac, wa, ce, re, tle, mle, ole, noData, unavailable }

const verdictText = {
  Verdict.ac: 'Đạt',
  Verdict.wa: 'Chưa đạt (sai kết quả)',
  Verdict.ce: 'Lỗi biên dịch',
  Verdict.re: 'Lỗi khi chạy',
  Verdict.tle: 'Quá thời gian',
  Verdict.mle: 'Vượt bộ nhớ',
  Verdict.ole: 'In ra quá nhiều dữ liệu',
  Verdict.noData: 'Không đủ dữ liệu để chấm',
  Verdict.unavailable: 'Chưa chấm được trên máy này',
};

class CaseResult {
  const CaseResult(this.verdict, this.ms, this.kb, this.test, this.output, this.stderr);
  final Verdict verdict;
  final int ms, kb;
  final TestCase? test;
  final String output, stderr;
}

class JudgeResult {
  JudgeResult(this.verdict, {this.message = '', this.cases = const [], this.total = 0, this.where = ''});
  final Verdict verdict;
  final String message, where;
  final List<CaseResult> cases;
  final int total;
  int get passed => cases.where((c) => c.verdict == Verdict.ac).length;
  int get maxMs => cases.fold(0, (m, c) => c.ms > m ? c.ms : m);
  CaseResult? get firstFail => cases.where((c) => c.verdict != Verdict.ac).firstOrNull;

  Map<String, dynamic> toJson() => {
    'v': verdict.name, 'm': message, 't': total, 'w': where,
    'c': [
      for (final c in cases)
        {'v': c.verdict.name, 'ms': c.ms, 'kb': c.kb, if (c.verdict != Verdict.ac) ...{'t': _cut(c.test), 'o': clip(c.output), 'e': clip(c.stderr)}},
    ],
  };
  static Map? _cut(TestCase? t) => t == null ? null : TestCase(clip(t.input), clip(t.expected), sample: t.sample, custom: t.custom).toJson();
  static JudgeResult from(Map j) => JudgeResult(
    Verdict.values.byName(j['v'] as String),
    message: '${j['m'] ?? ''}',
    total: j['t'] as int? ?? 0,
    where: '${j['w'] ?? ''}',
    cases: [
      for (final c in j['c'] as List? ?? const [])
        CaseResult(Verdict.values.byName((c as Map)['v'] as String), c['ms'] as int, c['kb'] as int, c['t'] == null ? null : TestCase.from(c['t'] as Map), '${c['o'] ?? ''}', '${c['e'] ?? ''}'),
    ],
  );
}

String clip(String s, [int n = 1500]) => s.length <= n ? s : '${s.substring(0, n)}\n… (đã cắt bớt, tổng ${s.length} ký tự)';

class RunOut {
  const RunOut(this.status, this.ms, this.kb, this.out, this.err);

  /// ok | re | tle | mle | ole | sandbox
  final String status;
  final int ms, kb;
  final String out, err;
}

/// Nơi biên dịch và chạy mã của người học với quyền bị hạn chế.
abstract class Sandbox {
  String get name;

  /// null nếu dùng được, ngược lại là lý do.
  Future<String?> problem();

  /// Trả về null nếu biên dịch được, ngược lại là thông báo lỗi.
  Future<String?> compile(Directory dir, String source);
  Future<RunOut> run(Directory dir, String input, int tlMs, int mlMb);
  Future<Directory> workDir();
}

/// Chấm lần lượt mọi ca; dừng ở ca sai đầu tiên. Chỉ trả "Đạt" khi đã thực sự chạy hết các ca.
Future<JudgeResult> judge(Sandbox sb, String source, List<TestCase> tests, bool Function(TestCase, String) accept, {int tlMs = 2000, int mlMb = 256, void Function(int done, int total)? progress}) async {
  if (tests.isEmpty) return JudgeResult(Verdict.noData, message: 'Bài này chưa có ca kiểm thử nào. Hãy thêm ví dụ vào/ra trước khi chấm.');
  if (source.trim().isEmpty) return JudgeResult(Verdict.ce, message: 'Chưa có mã nguồn.', total: tests.length);
  final why = await sb.problem();
  if (why != null) return JudgeResult(Verdict.unavailable, message: why, total: tests.length);
  final dir = await sb.workDir();
  try {
    final ce = await sb.compile(dir, source);
    if (ce != null) return JudgeResult(Verdict.ce, message: clip(ce, 6000), total: tests.length, where: sb.name);
    final res = <CaseResult>[];
    for (final t in tests) {
      progress?.call(res.length, tests.length);
      final r = await sb.run(dir, t.input, tlMs, mlMb);
      if (r.status == 'sandbox') return JudgeResult(Verdict.unavailable, message: 'Hộp cát từ chối chạy: ${r.err}', cases: res, total: tests.length, where: sb.name);
      final v = switch (r.status) {
        'ok' => accept(t, r.out) ? Verdict.ac : Verdict.wa,
        'tle' => Verdict.tle,
        'mle' => Verdict.mle,
        'ole' => Verdict.ole,
        _ => Verdict.re,
      };
      res.add(CaseResult(v, r.ms, r.kb, v == Verdict.ac ? null : t, v == Verdict.ac ? '' : clip(r.out), clip(r.err)));
      if (v != Verdict.ac) return JudgeResult(v, cases: res, total: tests.length, where: sb.name);
    }
    final onlySamples = tests.every((t) => t.sample);
    return JudgeResult(Verdict.ac, cases: res, total: tests.length, where: sb.name, message: onlySamples ? 'Chỉ mới chạy các ví dụ mẫu.' : '');
  } finally {
    try {
      await dir.delete(recursive: true);
    } catch (_) {}
  }
}

const _maxOut = 32 << 20;

/// Windows: `cpp_sandbox.exe` (đi kèm ứng dụng) chạy chương trình trong AppContainer + Job Object.
class WindowsSandbox extends Sandbox {
  WindowsSandbox(this.gpp);

  /// Đường dẫn g++ do người dùng chọn; rỗng thì tìm trong PATH.
  final String Function() gpp;
  static String helper = p.join(p.dirname(Platform.resolvedExecutable), 'cpp_sandbox.exe');
  static bool _tested = false;
  @override
  String get name => 'máy tính Windows này';

  Future<Map> _call(List<String> a, Duration limit) async {
    final pr = await Process.start(helper, a);
    final o = pr.stdout.transform(utf8.decoder).join(), e = pr.stderr.transform(const Utf8Decoder(allowMalformed: true)).join();
    final code = await pr.exitCode.timeout(limit, onTimeout: () {
      pr.kill(); // tắt tiến trình trợ giúp thì Job Object tự tắt chương trình bên trong
      return -9;
    });
    final line = const LineSplitter().convert(await o).lastOrNull;
    if (line == null) return {'status': 'sandbox', 'err': code == -9 ? 'Hộp cát không phản hồi.' : 'Hộp cát thoát với mã $code. ${await e}'};
    return jsonDecode(line) as Map;
  }

  Future<String?> findCompiler() async {
    final g = gpp().trim();
    if (g.isNotEmpty) return await File(g).exists() ? g : null;
    for (final d in (Platform.environment['PATH'] ?? '').split(';')) {
      if (d.isEmpty) continue;
      final f = File(p.join(d.replaceAll('"', ''), 'g++.exe'));
      if (await f.exists()) return f.path;
    }
    return null;
  }

  @override
  Future<String?> problem() async {
    if (!await File(helper).exists()) return 'Thiếu cpp_sandbox.exe cạnh ứng dụng. Hãy cài lại bằng bộ cài đầy đủ.';
    if (await findCompiler() == null) return 'Chưa tìm thấy trình biên dịch g++. Cài MinGW-w64 (xem Cài đặt → Trình biên dịch C++) rồi thử lại.';
    if (!_tested) {
      final r = await _call(['selftest'], const Duration(seconds: 30));
      if (r['status'] != 'ok') return 'Không tạo được môi trường cách ly trên máy này nên ứng dụng sẽ không chạy mã. Chi tiết: ${r['err']}';
      _tested = true;
    }
    return null;
  }

  @override
  Future<Directory> workDir() async {
    final base = Directory(p.join(Platform.environment['ProgramData'] ?? r'C:\ProgramData', 'HocTap13Ngay', 'cham'));
    await base.create(recursive: true);
    return base.createTemp('b');
  }

  @override
  Future<String?> compile(Directory dir, String source) async {
    await File(p.join(dir.path, 'main.cpp')).writeAsString(source);
    final r = await _call(['compile', (await findCompiler())!, dir.path], const Duration(seconds: 90));
    if (r['status'] == 'ok') return null;
    final log = File(p.join(dir.path, 'compile.txt'));
    final t = await log.exists() ? utf8.decode(await log.readAsBytes(), allowMalformed: true) : '';
    return r['status'] == 'tle' ? 'Biên dịch quá 60 giây nên đã dừng.' : (t.isEmpty ? '${r['err'] ?? 'Không rõ lỗi'}' : t);
  }

  @override
  Future<RunOut> run(Directory dir, String input, int tlMs, int mlMb) async {
    await File(p.join(dir.path, 'in.txt')).writeAsString(input);
    final r = await _call(['run', dir.path, '$tlMs', '$mlMb', '$_maxOut'], Duration(milliseconds: tlMs * 3 + 20000));
    return readRun(dir, '${r['status']}', r['ms'] as int? ?? 0, r['kb'] as int? ?? 0, '${r['err'] ?? ''}');
  }
}

Future<RunOut> readRun(Directory dir, String st, int ms, int kb, String err) async {
  Future<String> rd(String n) async {
    final f = File(p.join(dir.path, n));
    return await f.exists() ? utf8.decode(await f.readAsBytes(), allowMalformed: true) : '';
  }

  final e = await rd('err.txt');
  return RunOut(st, ms, kb, st == 'ole' ? '' : await rd('out.txt'), [if (err.isNotEmpty) err, if (e.isNotEmpty) e].join('\n'));
}

/// Linux (dùng khi phát triển): bubblewrap không mạng, hệ tệp chỉ đọc, giới hạn bằng ulimit/timeout.
class LinuxSandbox extends Sandbox {
  @override
  String get name => 'máy Linux này';
  @override
  Future<String?> problem() async {
    for (final x in ['bwrap', 'g++']) {
      final r = await Process.run('which', [x]);
      if (r.exitCode != 0) return 'Thiếu "$x" nên không thể chạy mã an toàn.';
    }
    return null;
  }

  @override
  Future<Directory> workDir() => Directory.systemTemp.createTemp('ht13');
  @override
  Future<String?> compile(Directory dir, String source) async {
    await File(p.join(dir.path, 'main.cpp')).writeAsString(source);
    final r = await Process.run('timeout', ['60', 'g++', '-std=c++17', '-O2', '-o', 'main', 'main.cpp'], workingDirectory: dir.path);
    return r.exitCode == 0 ? null : '${r.stderr}';
  }

  @override
  Future<RunOut> run(Directory dir, String input, int tlMs, int mlMb) async {
    await File(p.join(dir.path, 'in.txt')).writeAsString(input);
    final sw = Stopwatch()..start();
    final inner = 'ulimit -v ${mlMb * 1024} -f ${_maxOut ~/ 512} -u 64; exec timeout -s KILL ${tlMs / 1000} /w/main < /w/in.txt';
    final r = await Process.run('sh', ['-c', 'exec bwrap --unshare-all --die-with-parent --new-session --ro-bind /usr /usr --ro-bind /lib /lib --ro-bind /lib64 /lib64 --ro-bind /bin /bin --ro-bind "\$1" /w --chdir /tmp --tmpfs /tmp sh -c "\$2" > "\$1/out.txt" 2> "\$1/err.txt"', 'sh', dir.path, inner]);
    final ms = sw.elapsedMilliseconds, c = r.exitCode;
    final st = c == 0 ? 'ok' : ((c == 137 || c == 124) && ms >= tlMs ? 'tle' : (c == 153 ? 'ole' : 're'));
    return readRun(dir, st, ms, 0, c == 0 || st == 'tle' ? '' : 'Mã thoát $c');
  }
}

/// Android: không có cách biên dịch C++ an toàn ngay trên máy, nên gửi sang máy tính đã ghép nối sau khi người dùng đồng ý.
class NoSandbox extends Sandbox {
  @override
  String get name => 'thiết bị này';
  @override
  Future<String?> problem() async => 'Android không cho ứng dụng thường biên dịch và chạy mã C++ một cách an toàn. Hãy ghép nối với máy tính để chấm.';
  @override
  Future<String?> compile(Directory dir, String source) => throw UnsupportedError('');
  @override
  Future<RunOut> run(Directory dir, String input, int tlMs, int mlMb) => throw UnsupportedError('');
  @override
  Future<Directory> workDir() => throw UnsupportedError('');
}
