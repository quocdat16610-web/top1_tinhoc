import 'dart:math';
import 'dart:typed_data';

const noteNames = ['C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A', 'A#', 'B'];
const _shapes = {'': [0, 4, 7], 'm': [0, 3, 7], '7': [0, 4, 7, 10]};

class ChordGuess {
  const ChordGuess(this.name, this.confidence, this.level);

  /// Rỗng khi quá nhỏ hoặc không rõ.
  final String name;
  final double confidence, level;
}

/// Nhận hợp âm từ PCM 16-bit mono, hoàn toàn trên thiết bị: FFT → chroma 12 nốt → so với mẫu hợp âm.
class ChordDetector {
  ChordDetector(this.rate) : _win = Float64List.fromList([for (var i = 0; i < n; i++) 0.5 - 0.5 * cos(2 * pi * i / n)]);
  static const n = 8192, hop = 2048;
  final int rate;
  final Float64List _win;
  final Float64List _buf = Float64List(n);
  int _fill = 0;

  /// Đưa mẫu vào, trả về các ước lượng (khoảng 20 lần/giây).
  List<ChordGuess> add(Int16List pcm) {
    final out = <ChordGuess>[];
    for (final s in pcm) {
      _buf[_fill++] = s / 32768;
      if (_fill == n) {
        out.add(_analyze());
        _buf.setRange(0, n - hop, _buf, hop);
        _fill = n - hop;
      }
    }
    return out;
  }

  ChordGuess _analyze() {
    final re = Float64List(n), im = Float64List(n);
    var e = 0.0;
    for (var i = 0; i < n; i++) {
      e += _buf[i] * _buf[i];
      re[i] = _buf[i] * _win[i];
    }
    final rms = sqrt(e / n);
    if (rms < 0.006) return ChordGuess('', 0, rms);
    fft(re, im);
    final ch = Float64List(12), bin = rate / n;
    double mag(int k) => sqrt(re[k] * re[k] + im[k] * im[k]);
    for (var k = (75 / bin).ceil(); k < 1400 / bin; k++) {
      final a = mag(k - 1), b = mag(k), c = mag(k + 1);
      if (b < a || b < c) continue; // chỉ lấy đỉnh phổ
      final den = a - 2 * b + c, f = (k + (den == 0 ? 0 : 0.5 * (a - c) / den)) * bin;
      final m = 69 + 12 * log(f / 440) / ln2, r = m.round();
      if ((m - r).abs() > 0.4) continue;
      // Giảm ảnh hưởng của họa âm cao; căn bậc hai để một dây to không lấn át.
      ch[r % 12] += sqrt(b) * (f < 700 ? 1 : 700 / f * 0.6);
    }
    var norm = 0.0;
    for (final x in ch) {
      norm += x * x;
    }
    if (norm == 0) return ChordGuess('', 0, rms);
    norm = sqrt(norm);
    var best = -1.0, second = -1.0, name = '';
    for (var r = 0; r < 12; r++) {
      for (final s in _shapes.entries) {
        var dot = 0.0;
        for (final d in s.value) {
          dot += ch[(r + d) % 12];
        }
        // Hợp âm 7 phải trội rõ mới được chọn, tránh nhầm do họa âm.
        final v = dot / norm / sqrt(s.value.length) - (s.key == '7' ? 0.02 : 0);
        if (v > best) {
          second = best;
          best = v;
          name = noteNames[r] + s.key;
        } else if (v > second) {
          second = v;
        }
      }
    }
    final conf = ((best - 0.72) / 0.25).clamp(0.0, 1.0) * (0.55 + 0.45 * ((best - second) / 0.08).clamp(0.0, 1.0));
    return ChordGuess(conf < 0.15 ? '' : name, conf, rms);
  }
}

/// FFT tại chỗ, kích thước là lũy thừa của 2.
void fft(Float64List re, Float64List im) {
  final n = re.length;
  for (var i = 1, j = 0; i < n; i++) {
    var b = n >> 1;
    for (; j & b != 0; b >>= 1) {
      j ^= b;
    }
    j ^= b;
    if (i < j) {
      final a = re[i], c = im[i];
      re[i] = re[j];
      im[i] = im[j];
      re[j] = a;
      im[j] = c;
    }
  }
  for (var len = 2; len <= n; len <<= 1) {
    final w = -2 * pi / len, wr = cos(w), wi = sin(w), h = len >> 1;
    for (var i = 0; i < n; i += len) {
      var cr = 1.0, ci = 0.0;
      for (var k = 0; k < h; k++) {
        final a = i + k, b = a + h;
        final xr = re[b] * cr - im[b] * ci, xi = re[b] * ci + im[b] * cr;
        re[b] = re[a] - xr;
        im[b] = im[a] - xi;
        re[a] += xr;
        im[a] += xi;
        final t = cr * wr - ci * wi;
        ci = cr * wi + ci * wr;
        cr = t;
      }
    }
  }
}

class ChordEvent {
  ChordEvent(this.name, this.confidence, this.changeMs, this.target);
  String name;
  double confidence;

  /// Thời gian từ lúc rời hợp âm trước tới lúc hợp âm này ổn định.
  final int? changeMs;
  final String target;

  /// true/false do người học xác nhận; null là theo máy.
  bool? manual;
  bool get correct => manual ?? sameChord(name, target);
}

/// Coi hợp âm 7 và hợp âm gốc là một khi so với mục tiêu (rất dễ nhầm qua micro).
bool sameChord(String a, String b) => a.isNotEmpty && a.replaceAll('7', '') == b.replaceAll('7', '');

/// Theo dõi chuỗi hợp âm trong buổi tập và đo thời gian chuyển.
class ChordTracker {
  ChordTracker(this.targets);
  final List<String> targets;
  final List<ChordEvent> events = [];
  String current = '';
  int _pos = 0, _run = 0;
  String _cand = '';
  double _confSum = 0;
  int? _leftAt, _candAt;
  static const stable = 4;

  String get next => targets.isEmpty ? '' : targets[_pos % targets.length];

  /// [ms]: thời điểm tính từ đầu buổi tập.
  ChordEvent? feed(ChordGuess g, int ms) {
    if (g.name == current && g.name.isNotEmpty) {
      _leftAt = null;
      _run = 0;
      _cand = '';
      return null;
    }
    if (current.isNotEmpty) _leftAt ??= ms;
    if (g.name.isEmpty || g.confidence < 0.35) return null;
    if (g.name != _cand) {
      _cand = g.name;
      _run = 0;
      _confSum = 0;
      _candAt = ms;
    }
    _run++;
    _confSum += g.confidence;
    if (_run < stable) return null;
    final e = ChordEvent(_cand, _confSum / _run, _leftAt == null || current.isEmpty ? null : max(0, _candAt! - _leftAt!), next);
    events.add(e);
    current = _cand;
    _leftAt = null;
    _cand = '';
    _run = 0;
    if (e.correct) _pos++;
    return e;
  }

  void skip() => _pos++;
  int get correct => events.where((e) => e.correct).length;
  int? get avgChange {
    final x = events.map((e) => e.changeMs).whereType<int>().where((v) => v < 8000).toList();
    return x.isEmpty ? null : x.reduce((a, b) => a + b) ~/ x.length;
  }
}
