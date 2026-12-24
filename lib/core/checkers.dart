import 'dart:math';

List<String> _tk(String s) => s.split(RegExp(r'\s+')).where((x) => x.isNotEmpty).toList();
bool _eq(List<String> a, List<String> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

bool _near(String a, String b, double abs) {
  final x = double.tryParse(a), y = double.tryParse(b);
  return x != null && y != null && x.isFinite && (x - y).abs() <= abs * max(1.0, abs >= 1e-3 ? 1.0 : y.abs()) + 1e-12;
}

bool _floats(List<String> o, List<String> e, double abs) {
  if (o.length != e.length) return false;
  for (var i = 0; i < o.length; i++) {
    if (o[i] != e[i] && !_near(o[i], e[i], abs)) return false;
  }
  return true;
}

/// Con trỏ đọc token.
class _R {
  _R(String s) : t = _tk(s);
  final List<String> t;
  int p = 0;
  bool get end => p >= t.length;
  String w() => p < t.length ? t[p++] : throw const FormatException('thiếu dữ liệu');
  int i() => int.parse(w());
  List<int> n(int k) => [for (var j = 0; j < k; j++) i()];
}

/// So đáp án. [input], [expected] từ bộ kiểm thử, [out] từ chương trình của người học.
/// Với bài có nhiều đáp án đúng, kiểm tra trực tiếp tính hợp lệ của [out].
bool check(String checker, String input, String expected, String out) {
  final o = _tk(out), e = _tk(expected);
  if (checker == 'tokens') return _eq(o, e);
  final f = _checkers[checker];
  if (f == null) return _eq(o, e);
  try {
    return f(input, expected, out);
  } on Exception {
    return false; // in thiếu hoặc sai kiểu
  } on RangeError {
    return false;
  }
}

/// Đọc lần lượt từng bộ dữ liệu; [one] trả về false nếu bộ đó sai.
bool _each(String i, String e, String o, bool Function(_R i, _R e, _R o) one) {
  final a = _R(i), b = _R(e), c = _R(o);
  for (var t = a.i(); t > 0; t--) {
    if (!one(a, b, c)) return false;
  }
  return c.end;
}

bool _prime(int n) {
  if (n < 2) return false;
  for (var i = 2; i * i <= n; i++) {
    if (n % i == 0) return false;
  }
  return true;
}

typedef Checker = bool Function(String i, String e, String o);
final Map<String, Checker> _checkers = {
  'float2': (i, e, o) => _floats(_tk(o), _tk(e), 0.0100001),
  'float3': (i, e, o) => _floats(_tk(o), _tk(e), 0.0010001),
  'float6': (i, e, o) => _floats(_tk(o), _tk(e), 1e-6),
  'room': _room,
  'money': _money,
  'round10': _round10,
  'composite2': (i, e, o) {
    final n = _R(i).i(), r = _R(o), a = r.i(), b = r.i();
    return r.end && a + b == n && a > 1 && b > 1 && !_prime(a) && !_prime(b);
  },
  'square': (i, e, o) {
    final a = _tk(o), b = _tk(e);
    if (a.length != 4) return _eq(a, b);
    return _eq(a, b) || _eq([a[2], a[3], a[0], a[1]], b);
  },
  'firstdigit': _firstDigit,
  'kstring': (i, e, o) {
    final r = _R(i), k = r.i(), s = r.w(), a = _tk(o);
    if (_tk(e).first == '-1') return a.length == 1 && a[0] == '-1';
    if (a.length != 1 || a[0].length != s.length) return false;
    final x = a[0], u = x.substring(0, x.length ~/ k);
    return u * k == x && (x.split('')..sort()).join() == (s.split('')..sort()).join();
  },
  'rps': (i, e, o) => _each(i, e, o, (a, b, c) {
    final n = a.i(), r = a.i(), p = a.i(), s = a.i(), t = a.w();
    if (b.w() == 'NO') return c.w() == 'NO';
    b.w();
    if (c.w() != 'YES') return false;
    final x = c.w();
    int cnt(String k) => k.allMatches(x).length;
    var win = 0;
    for (var j = 0; j < n && j < x.length; j++) {
      if (const {'RS', 'PR', 'SP'}.contains(x[j] + t[j])) win++;
    }
    return x.length == n && cnt('R') == r && cnt('P') == p && cnt('S') == s && 2 * win >= n;
  }),
  'robot': (i, e, o) => _each(i, e, o, (a, b, c) {
    final s = a.w(), k = b.i();
    if (c.i() != k) return false;
    if (k == 0) return true;
    b.w();
    final x = c.w();
    if (x.length != k) return false;
    for (final d in ['L', 'R', 'U', 'D']) {
      if (d.allMatches(x).length > d.allMatches(s).length) return false;
    }
    var px = 0, py = 0;
    final seen = <(int, int)>{};
    for (final d in x.split('')) {
      if (!seen.add((px, py))) return false;
      switch (d) {
        case 'L':
          px--;
        case 'R':
          px++;
        case 'U':
          py++;
        case 'D':
          py--;
        default:
          return false;
      }
    }
    return px == 0 && py == 0;
  }),
  'ebne': (i, e, o) => _each(i, e, o, (a, b, c) {
    a.i();
    final s = a.w(), x = c.w();
    if (b.w() == '-1') return x == '-1';
    if (!RegExp(r'^[1-9]\d*$').hasMatch(x)) return false;
    final d = x.split('').map(int.parse).toList();
    if (d.last.isEven || d.fold<int>(0, (p, q) => p + q).isOdd) return false;
    // Đề cho phép xóa và sắp lại chữ số: chỉ cần số lượng từng chữ số không vượt quá.
    for (var k = 0; k < 10; k++) {
      if ('$k'.allMatches(x).length > '$k'.allMatches(s).length) return false;
    }
    return true;
  }),
  'pairzero': (i, e, o) {
    final a = _R(i).t.skip(1).map(int.parse).toList(), r = _R(o), x = r.i(), y = r.i();
    if (!r.end) return false;
    if (_tk(e).first == '-1') return x == -1 && y == -1;
    return x != y && x >= 1 && y >= 1 && x <= a.length && y <= a.length && a[x - 1] + a[y - 1] == 0;
  },
  'teams': (i, e, o) {
    final a = _R(i).t.skip(1).map(int.parse).toList(), r = _R(o), m = r.i();
    if (m != _R(e).i()) return false;
    final used = <int>{};
    for (var k = 0; k < m; k++) {
      final t = r.n(3);
      if (t.any((x) => x < 1 || x > a.length || !used.add(x)) || t.map((x) => a[x - 1]).toSet().length != 3) return false;
    }
    return r.end;
  },
  'oddsplit': (i, e, o) => _each(i, e, o, (a, b, c) {
    final n = a.i(), k = a.i(), v = a.n(n);
    if (b.w() == 'NO') return c.w() == 'NO';
    b.n(k);
    if (c.w() != 'YES') return false;
    final r = c.n(k);
    var p = 0;
    for (final x in r) {
      if (x <= p || x > n) return false;
      if (v.sublist(p, x).where((z) => z.isOdd).length.isEven) return false;
      p = x;
    }
    return p == n;
  }),
  'circle': (i, e, o) => _each(i, e, o, (a, b, c) {
    final n = a.i(), v = a.n(n);
    if (b.w() == 'NO') return c.w() == 'NO';
    b.n(n);
    if (c.w() != 'YES') return false;
    final r = c.n(n);
    if ('${[...r]..sort()}' != '${[...v]..sort()}') return false;
    for (var j = 0; j < n; j++) {
      if (r[j] >= r[(j + 1) % n] + r[(j + n - 1) % n]) return false;
    }
    return true;
  }),
};

bool _room(String i, String e, String o) {
  final q = _R(i), n = q.i(), a = q.i(), b = q.i(), best = _R(e).i(), r = _R(o);
  final s = r.i(), x = r.i(), y = r.i();
  return r.end && s == best && x >= a && y >= b && x * y == s && s >= 6 * n;
}

bool _money(String i, String e, String o) {
  final q = _R(i), n = q.i(), a = q.i(), b = q.i(), r = _R(o);
  if (_tk(e).first == 'NO') return r.w() == 'NO' && r.end;
  if (r.w() != 'YES') return false;
  final x = r.i(), y = r.i();
  return r.end && x >= 0 && y >= 0 && x <= n && y <= n && a * x + b * y == n;
}

bool _round10(String i, String e, String o) {
  final n = _R(i).i(), r = _R(o), x = r.i();
  if (!r.end || x % 10 != 0 || x < 0) return false;
  final m = n % 10, d = (x - n).abs();
  return d == min(m, 10 - m);
}

bool _firstDigit(String i, String e, String o) => _each(i, e, o, (q, b, c) {
  final da = q.i(), db = q.i();
  if (b.w() == '-1') return c.w() == '-1';
  b.w();
  final x = c.i(), y = c.i();
  return x > 0 && y == x + 1 && x <= 1000000000 && y <= 1000000000 && '$x'.startsWith('$da') && '$y'.startsWith('$db');
});
