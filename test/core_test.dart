import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hoctap13/core/bank.dart';
import 'package:hoctap13/core/checkers.dart';
import 'package:hoctap13/core/chords.dart';
import 'package:hoctap13/core/judge.dart';
import 'package:hoctap13/core/lessons.dart';
import 'package:hoctap13/core/store.dart';
import 'package:hoctap13/core/sync.dart';

/// Tiếng gảy dây mô phỏng (Karplus–Strong) cho một hợp âm.
Int16List strum(List<int> midi, int rate, double sec, Random r) {
  final n = (rate * sec).round(), out = Float64List(n);
  for (final (k, m) in midi.indexed) {
    final f = 440 * pow(2, (m - 69) / 12), len = (rate / f).round(), off = k * rate ~/ 100;
    final buf = List.generate(len, (_) => r.nextDouble() * 2 - 1);
    for (var i = off, p = 0; i < n; i++, p = (p + 1) % len) {
      out[i] += buf[p];
      buf[p] = (buf[p] + buf[(p + 1) % len]) * 0.498;
    }
  }
  return Int16List.fromList([for (final x in out) (x / midi.length * 20000 + (r.nextDouble() - .5) * 200).round().clamp(-32768, 32767)]);
}

const shapes = {
  'C': [48, 52, 55, 60, 64], 'G': [43, 47, 50, 55, 59, 67], 'Am': [45, 52, 57, 60, 64], 'Em': [40, 47, 52, 55, 59, 64],
  'D': [50, 57, 62, 66], 'Dm': [50, 57, 62, 65], 'E': [40, 47, 52, 56, 59, 64], 'A': [45, 52, 57, 61, 64], 'F': [41, 48, 53, 57, 60, 65], //
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('kho bài: 200 bài, mọi đáp án mẫu được trình chấm chấp nhận và đáp án sai bị loại', () async {
    final bank = Bank(Store(), null);
    await bank.load();
    expect(bank.all.length, 200);
    for (final p in bank.all) {
      final ts = await bank.tests(p);
      expect(ts.length, p.nTests);
      expect(ts.length, greaterThanOrEqualTo(4), reason: p.label);
      for (final t in ts) {
        expect(bank.accepts(p, t, t.expected), isTrue, reason: '${p.label} ${p.checker}: ${clip(t.input, 200)} -> ${clip(t.expected, 200)}');
        expect(bank.accepts(p, t, ''), t.expected.trim().isEmpty, reason: '${p.label}: chấp nhận đáp án rỗng');
        expect(bank.accepts(p, t, '${t.expected}\n77777 1'), isFalse, reason: '${p.label}: chấp nhận phần thừa');
      }
    }
  });
  test('trình chấm nhiều đáp án', () {
    expect(check('robot', '1\nLRU\n', '2\nLR\n', '2\nRL\n'), isTrue);
    expect(check('robot', '1\nLRU\n', '2\nLR\n', '2\nLU\n'), isFalse);
    expect(check('oddsplit', '1\n5 3\n7 18 3 14 1\n', 'YES\n1 3 5\n', 'YES\n2 4 5\n'), isTrue);
    expect(check('oddsplit', '1\n5 3\n7 18 3 14 1\n', 'YES\n1 3 5\n', 'YES\n1 2 5\n'), isFalse);
    expect(check('circle', '1\n6\n1 4 5 6 7 8\n', 'YES\n1 4 5 6 8 7\n', 'YES\n4 1 6 8 7 5\n'), isTrue);
    expect(check('circle', '1\n6\n1 4 5 6 7 8\n', 'YES\n1 4 5 6 8 7\n', 'YES\n5 1 8 6 7 4\n'), isFalse);
    expect(check('round10', '15\n', '10\n', '20\n'), isTrue);
    expect(check('float2', '', '21.89\n', '21.90'), isTrue);
    expect(check('float2', '', '21.89\n', '21.95'), isFalse);
    expect(check('float2', '', '21.89\n', 'nan'), isFalse);
    expect(check('ebne', '1\n4\n1227\n', '17\n', '1227'), isTrue);
    expect(check('ebne', '1\n4\n1227\n', '17\n', '27'), isFalse);
  });

  group('kho dữ liệu', () {
    test('bản sửa sau thắng, xóa được đồng bộ, bảng local không rời máy', () async {
      final a = Store(), b = Store();
      a.put('progress', '1', {'ac': true});
      a.put('local', 'pair', {'key': 'bimat'});
      a.put('source', '1', {'s': 'int main'});
      final e = jsonDecode(jsonEncode(a.export())) as Rec;
      expect(e.keys, ['progress']);
      expect(b.merge(e), 1);
      expect(b.merge(e), 0);
      b.delete('progress', '1');
      a.merge(jsonDecode(jsonEncode(b.export())) as Rec);
      expect(a.get('progress', '1'), isNull);
      expect(b.merge({'local': {'pair': {'u': 9, 'key': 'x'}}, 'source': {'1': {'u': 9}}, 'progress': {'9': {'u': 1 << 60}}}), 0);
    });
    test('lưu, đọc lại và khôi phục khi tệp hỏng', () async {
      final d = await Directory.systemTemp.createTemp(), f = File('${d.path}/d.json');
      final s = Store(f)..put('note', '1', {'t': 'xin chào'});
      await s.flush();
      s.put('note', '1', {'t': 'lần 2'});
      await s.flush();
      await f.writeAsString('{hỏng');
      final r = Store(f);
      await r.load();
      expect(r.get('note', '1')!['t'], 'xin chào');
      expect(r.loadWarning, isNotNull);
      await d.delete(recursive: true);
    });
  });

  group('đồng bộ', () {
    test('mã hóa: đúng khóa mở được, sai khóa/sửa/phát lại bị từ chối', () async {
      final k = List.filled(32, 7), h = List.filled(16, 1), g = List.filled(16, 2);
      final a = await SecureLink.create(k, h, g, host: true), b = await SecureLink.create(k, h, g, host: false);
      final x = await a.seal({'t': 'xin chào'});
      expect(utf8.decode(x, allowMalformed: true).contains('xin'), isFalse);
      final bad = Uint8List.fromList(x)..[12] ^= 1;
      await expectLater(b.open(bad), throwsA(isA<SecretBoxAuthenticationError>()));
      expect((await b.open(x))['t'], 'xin chào');
      await expectLater(b.open(x), throwsFormatException);
      final c = await SecureLink.create(List.filled(32, 8), h, g, host: false);
      await expectLater(c.open(await a.seal({'t': 1})), throwsA(isA<SecretBoxAuthenticationError>()));
      await expectLater(a.open(await a.seal({'t': 1})), throwsA(isA<SecretBoxAuthenticationError>()), reason: 'phản xạ gói tin');
    });
    test('hai máy ghép nối qua mạng thật (loopback)', () async {
      expect(validCode(newPairCode()), isTrue);
      final code = newPairCode(), a = Store(), b = Store();
      const port = 47991;
      final host = SyncService(a, isHost: true, port: port), guest = SyncService(b, isHost: false, port: port);
      a.put('progress', '5', {'ac': true});
      b.put('progress', '6', {'self': true});
      await host.pair(code);
      await guest.pair(code.toLowerCase(), address: '127.0.0.1');
      Future<void> until(bool Function() f) async {
        for (var i = 0; i < 100 && !f(); i++) {
          await Future<void>.delayed(const Duration(milliseconds: 50));
        }
        expect(f(), isTrue);
      }

      await until(() => a.get('progress', '6') != null && b.get('progress', '5') != null);
      b.put('note', '1', {'t': 'riêng tư'});
      b.put('progress', '7', {'ac': true});
      await until(() => a.get('progress', '7') != null);
      expect(a.get('note', '1'), isNull, reason: 'ghi chú chỉ đồng bộ khi bật');
      final got = host.messages.firstWhere((m) => m['t'] == 'call');
      guest.send({'t': 'call', 'state': 'ringing'});
      expect((await got.timeout(const Duration(seconds: 3)))['state'], 'ringing');
      await guest.stop();
      await until(() => !host.connected);
      final evil = Store(), e = SyncService(evil, isHost: false, port: port);
      await e.pair(newPairCode(), address: '127.0.0.1');
      await Future<void>.delayed(const Duration(milliseconds: 600));
      expect(host.connected, isFalse);
      expect(evil.get('progress', '5'), isNull);
      await e.stop();
      await host.stop();
    }, timeout: const Timeout(Duration(seconds: 60)));
  });

  group('chấm C++ (hộp cát Linux)', () {
    final sb = LinuxSandbox();
    final tests = [const TestCase('1 2\n', '3\n', sample: true), const TestCase('5 6\n', '11\n')];
    Future<JudgeResult> j(String body, {List<TestCase>? ts, int tl = 1500}) => judge(sb, '#include <bits/stdc++.h>\n#include <unistd.h>\nusing namespace std;\nint main(){$body}', ts ?? tests, (t, o) => check('tokens', t.input, t.expected, o), tlMs: tl);
    Future<void> ok(Future<JudgeResult> r, Verdict v) async => expect((await r).verdict, v);
    test('các kết luận', () async {
      if (!Platform.isLinux || await sb.problem() != null) return markTestSkipped('không có bwrap');
      final probe = await j('int a,b;cin>>a>>b;cout<<a+b;');
      if (probe.message.contains('bwrap') || (probe.firstFail?.stderr.contains('bwrap') ?? false)) return markTestSkipped('môi trường không cho bwrap');
      expect(probe.verdict, Verdict.ac, reason: '${probe.message} ${probe.firstFail?.stderr}');
      expect((probe.passed, probe.total), (2, 2));
      await ok(j('int a,b;cin>>a>>b;cout<<3;'), Verdict.wa);
      await ok(j('volatile int x=0;for(;;)x=x+1;', tl: 400), Verdict.tle);
      await ok(j('int*p=nullptr;*p=1;'), Verdict.re);
      await ok(j('int x = "a";'), Verdict.ce);
      await ok(j('', ts: const []), Verdict.noData);
      // Không đọc được tệp người dùng, không ghi ra ngoài.
      final home = File('${Directory.systemTemp.path}/ht13_bimat')..writeAsStringSync('x');
      final r = await j('ifstream f("${home.path}");cout<<(f?1:0)<<(ofstream("/usr/ht13")?1:0)<<(ofstream("/w/x")?1:0);', ts: const [TestCase('', '000')]);
      expect(r.verdict, Verdict.ac, reason: r.firstFail?.output);
      home.deleteSync();
    }, timeout: const Timeout(Duration(minutes: 2)));
  });

  test('nhận hợp âm trên âm thanh mô phỏng', () {
    var ok = 0, all = 0;
    for (var s = 0; s < 4; s++) {
      for (final e in shapes.entries) {
        final d = ChordDetector(44100);
        final g = d.add(strum(e.value, 44100, 1.2, Random(s))).skip(2).toList();
        final v = <String, double>{};
        for (final x in g.where((x) => x.name.isNotEmpty)) {
          v[x.name.replaceAll('7', '')] = (v[x.name.replaceAll('7', '')] ?? 0) + x.confidence;
        }
        all++;
        final best = v.isEmpty ? '' : v.entries.reduce((a, b) => a.value > b.value ? a : b).key;
        if (best == e.key) ok++; else printOnFailure('${e.key} -> $v');
      }
    }
    printOnFailure('$ok/$all');
    expect(ok / all, greaterThan(0.9));
    final quiet = ChordDetector(44100).add(Int16List(44100));
    expect(quiet.every((x) => x.name.isEmpty), isTrue);
  });
  test('đo thời gian chuyển hợp âm', () {
    final t = ChordTracker(['C', 'G']);
    var ms = 0;
    void f(String n, int k) {
      for (var i = 0; i < k; i++) {
        t.feed(ChordGuess(n, n.isEmpty ? 0 : .8, .1), ms += 50);
      }
    }

    f('C', 10);
    f('', 6);
    f('G', 10);
    expect(t.events.map((e) => e.name), ['C', 'G']);
    expect(t.correct, 2);
    expect(t.events[1].changeMs, inInclusiveRange(250, 400));
    t.events[1].manual = false;
    expect(t.correct, 1);
  });
  test('bài học: 13 bài, đáp án hợp lệ', () {
    expect(lessons.length, 13);
    for (final l in lessons) {
      expect(l.quiz.length, 5);
      for (final q in l.quiz) {
        expect(q.options.toSet().length, 4, reason: q.q);
        expect(q.answer, inInclusiveRange(0, 3));
      }
    }
  });
}
