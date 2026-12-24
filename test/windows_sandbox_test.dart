@TestOn('windows')
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hoctap13/core/bank.dart';
import 'package:hoctap13/core/checkers.dart';
import 'package:hoctap13/core/judge.dart';

/// Chạy trên máy Windows thật (CI): đặt CPP_SANDBOX là đường dẫn cpp_sandbox.exe vừa build.
void main() {
  final exe = Platform.environment['CPP_SANDBOX'];
  final sb = WindowsSandbox(() => '');
  setUpAll(() {
    if (exe != null) WindowsSandbox.helper = exe;
  });
  const sum = [TestCase('1 2\n', '3\n', sample: true), TestCase('5 6\n', '11\n')];
  Future<JudgeResult> j(String body, {List<TestCase> ts = sum, int tl = 1000, int ml = 128, String top = ''}) =>
      judge(sb, '#include <bits/stdc++.h>\n#include <winsock2.h>\n#include <windows.h>\nusing namespace std;\n$top\nint main(){$body}', ts, (t, o) => check('tokens', t.input, t.expected, o), tlMs: tl, mlMb: ml);
  void t(String name, Future<void> Function() f) => test(name, f, skip: exe == null ? 'thiếu CPP_SANDBOX' : false, timeout: const Timeout(Duration(minutes: 3)));
  String why(JudgeResult r) => '${r.verdict} ${r.message} | ${r.firstFail?.output} | ${r.firstFail?.stderr}';

  t('tự kiểm tra hộp cát', () async => expect(await sb.problem(), isNull));
  t('đúng, sai, lỗi biên dịch, thiếu dữ liệu', () async {
    var r = await j('int a,b;cin>>a>>b;cout<<a+b;');
    expect(r.verdict, Verdict.ac, reason: why(r));
    r = await j('int a,b;cin>>a>>b;cout<<3;');
    expect(r.verdict, Verdict.wa, reason: why(r));
    r = await j('int x="a";');
    expect(r.verdict, Verdict.ce, reason: why(r));
    expect(r.message, contains('error'));
    expect((await j('', ts: const [])).verdict, Verdict.noData);
  });
  t('quá thời gian: lặp vô hạn và ngủ', () async {
    var r = await j('volatile int x=0;for(;;)x++;', tl: 500);
    expect(r.verdict, Verdict.tle, reason: why(r));
    r = await j('Sleep(60000);', tl: 500);
    expect(r.verdict, Verdict.tle, reason: why(r));
  });
  t('lỗi khi chạy', () async {
    for (final b in ['volatile int*p=nullptr;*p=1;', 'volatile int z=0;cout<<10/z;', 'throw runtime_error("x");', 'return 5;', 'vector<int> v;v.at(3);']) {
      final r = await j(b);
      expect(r.verdict, Verdict.re, reason: '$b ${why(r)}');
    }
  });
  t('tràn ngăn xếp nhưng đệ quy 100 nghìn tầng vẫn chạy', () async {
    var r = await j('cout<<(f(0)?0:0);', top: 'int f(int x){volatile char b[200];b[x%200]=1;return f(x+1)+b[0];}');
    expect(r.verdict, isNot(Verdict.ac), reason: why(r));
    r = await j('cout<<f(100000);', top: 'int f(int x){volatile char b[100];b[0]=1;return x?f(x-1)+b[0]:0;}', ts: const [TestCase('', '100000')]);
    expect(r.verdict, Verdict.ac, reason: why(r));
  });
  t('quá bộ nhớ', () async {
    final r = await j('vector<char*> v;for(int i=0;i<1000;i++){char*p=new char[4<<20];memset(p,1,4<<20);v.push_back(p);}cout<<v.size();', ml: 64);
    expect(r.verdict, anyOf(Verdict.mle, Verdict.re), reason: why(r));
  });
  t('in quá nhiều bị dừng', () async {
    final r = await j('string s(1<<16,\'x\');for(;;)cout<<s;', tl: 5000);
    expect(r.verdict, isNot(Verdict.ac), reason: why(r));
  });
  t('không đọc tệp người dùng, không ghi, không tạo tiến trình, không mạng', () async {
    final home = File('${Directory.systemTemp.path}\\ht13_bimat.txt')..writeAsStringSync('x');
    final path = home.path.replaceAll(r'\', '/');
    final r = await j('''
      ifstream f("$path"); cout<<(f?1:0);
      ofstream g("ghi.txt"); cout<<(g?1:0);
      ofstream k("C:/ProgramData/ht13_ghi.txt"); cout<<(k?1:0);
      STARTUPINFOA si{}; si.cb=sizeof si; PROCESS_INFORMATION pi{}; char c[]="cmd.exe /c exit";
      cout<<(CreateProcessA(0,c,0,0,0,0,0,0,&si,&pi)?1:0);
      cout<<(getenv("USERPROFILE")?1:0);
    ''', ts: const [TestCase('', '00000')]);
    home.deleteSync();
    expect(r.verdict, Verdict.ac, reason: why(r));
  });
}
