import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:cryptography/dart.dart';
import 'package:flutter/foundation.dart';

import 'store.dart';

const syncPort = 47813, findPort = 47814;
const _abc = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

/// Mã ghép nối 20 ký tự (100 bit) sinh ngẫu nhiên trên máy tính.
String newPairCode() {
  final r = Random.secure();
  final s = List.generate(20, (_) => _abc[r.nextInt(32)]).join();
  return [for (var i = 0; i < 20; i += 5) s.substring(i, i + 5)].join('-');
}

String normCode(String s) => s.toUpperCase().replaceAll(RegExp('[^A-Z0-9]'), '');
bool validCode(String s) => normCode(s).length == 20 && normCode(s).split('').every(_abc.contains);

/// Dẫn xuất khóa từ mã ghép nối (PBKDF2, chạy ở isolate riêng để không đứng giao diện).
Future<List<int>> deriveKey(String code) {
  final c = normCode(code);
  return Isolate.run(() async {
    final k = await DartPbkdf2(macAlgorithm: const DartHmac(DartSha256()), iterations: 60000, bits: 256).deriveKeyFromPassword(password: c, nonce: utf8.encode('hoctap13/ghep-noi/v1'));
    return k.extractBytes();
  });
}

/// Đường truyền mã hóa AES-256-GCM. Mỗi phiên có khóa riêng cho từng chiều; số đếm tăng dần chống phát lại.
class SecureLink {
  SecureLink._(this._tx, this._rx);
  final SecretKey _tx, _rx;
  static final _gcm = AesGcm.with256bits();
  int _n = 0, _last = 0;

  static Future<SecureLink> create(List<int> key, List<int> hostNonce, List<int> guestNonce, {required bool host}) async {
    Future<SecretKey> d(String i) => Hkdf(hmac: Hmac.sha256(), outputLength: 32).deriveKey(secretKey: SecretKey(key), nonce: [...hostNonce, ...guestNonce], info: utf8.encode(i));
    final h = await d('host->guest'), g = await d('guest->host');
    return SecureLink._(host ? h : g, host ? g : h);
  }

  static Uint8List _nonce(int n) => Uint8List(12)..buffer.asByteData().setUint64(4, n);
  Future<Uint8List> seal(Map m) async {
    final n = ++_n;
    final b = await _gcm.encrypt(gzip.encode(utf8.encode(jsonEncode(m))), secretKey: _tx, nonce: _nonce(n));
    return Uint8List.fromList([..._nonce(n).sublist(4), ...b.cipherText, ...b.mac.bytes]);
  }

  Future<Map> open(List<int> d) async {
    if (d.length < 24) throw const FormatException('gói tin quá ngắn');
    final n = Uint8List.fromList(d.sublist(0, 8)).buffer.asByteData().getUint64(0);
    if (n <= _last) throw const FormatException('gói tin lặp lại');
    final t = await _gcm.decrypt(SecretBox(d.sublist(8, d.length - 16), nonce: _nonce(n), mac: Mac(d.sublist(d.length - 16))), secretKey: _rx);
    _last = n;
    return jsonDecode(utf8.decode(gzip.decode(t))) as Map;
  }
}

class _Conn {
  _Conn(this.ws, this.link);
  final WebSocket ws;
  final SecureLink link;
  Future<void> _q = Future.value();
  void send(Map m) => _q = _q.then((_) async {
    try {
      ws.add(await link.seal(m));
    } catch (_) {}
  });
}

/// Đồng bộ trực tiếp giữa hai thiết bị trong cùng mạng nội bộ, không qua máy chủ nào.
class SyncService extends ChangeNotifier {
  SyncService(this.store, {required this.isHost, this.port = syncPort});
  final Store store;

  /// Máy tính làm máy chủ, điện thoại kết nối vào.
  final bool isHost;
  final int port;
  HttpServer? _srv;
  RawDatagramSocket? _udp;
  _Conn? _c;
  Timer? _retry, _ping;
  bool _busy = false, _on = false;
  List<int>? _key;
  String status = 'Chưa ghép nối';
  String? peerName;
  Duration skew = Duration.zero;
  bool get connected => _c != null;
  bool get paired => _key != null;

  /// Thông điệp ngoài đồng bộ dữ liệu: call, judge, judgeResult, judgeProgress.
  final _msg = StreamController<Map>.broadcast();
  Stream<Map> get messages => _msg.stream;

  void _st(String s) {
    status = s;
    notifyListeners();
  }

  /// Bắt đầu theo khóa đã lưu trong bảng `local`.
  Future<void> start() async {
    final k = store.get('local', 'pair');
    if (k == null) return;
    _key = base64Decode(k['key'] as String);
    _on = true;
    store.onLocalChange = (t, id, r) {
      if (store.shouldSync(t)) _c?.send({'t': 'sync', 'd': {t: {id: r}}});
    };
    if (isHost) {
      await _listen();
    } else {
      unawaited(_connect());
      _retry = Timer.periodic(const Duration(seconds: 8), (_) => _connect());
    }
  }

  Future<void> stop() async {
    _on = false;
    _retry?.cancel();
    _ping?.cancel();
    _udp?.close();
    _udp = null;
    await _c?.ws.close();
    _c = null;
    await _srv?.close(force: true);
    _srv = null;
  }

  Future<void> pair(String code, {String? address}) async {
    await stop();
    store.put('local', 'pair', {'key': base64Encode(await deriveKey(code)), if (isHost) 'code': code, 'addr': address ?? ''});
    await start();
  }

  Future<void> unpair() async {
    await stop();
    store.delete('local', 'pair');
    _key = null;
    peerName = null;
    _st('Chưa ghép nối');
  }

  static List<int> _rand() => List.generate(16, (_) => Random.secure().nextInt(256));

  Future<void> _listen() async {
    try {
      final s = _srv = await HttpServer.bind(InternetAddress.anyIPv4, port);
      _st('Đang chờ điện thoại kết nối');
      s.listen((q) async {
        try {
          if (q.uri.path != '/ht13' || !WebSocketTransformer.isUpgradeRequest(q)) {
            q.response.statusCode = 404;
            return await q.response.close();
          }
          final ws = await WebSocketTransformer.upgrade(q);
          await _handshake(ws);
        } catch (_) {}
      });
      if (port == syncPort) {
        final u = _udp = await RawDatagramSocket.bind(InternetAddress.anyIPv4, findPort, reuseAddress: true);
        u.listen((_) {
          final d = u.receive();
          if (d != null && utf8.decode(d.data, allowMalformed: true) == 'HT13?') u.send(utf8.encode('HT13!$port'), d.address, d.port);
        }, onError: (_) {});
      }
    } on SocketException catch (e) {
      _st('Không mở được cổng $port: ${e.osError?.message ?? e.message}');
    }
  }

  /// Tìm máy tính trong mạng bằng gói quảng bá UDP.
  Future<String?> _discover() async {
    final u = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
    u.broadcastEnabled = true;
    final done = Completer<String?>();
    u.listen((_) {
      final d = u.receive();
      if (d != null && utf8.decode(d.data, allowMalformed: true).startsWith('HT13!') && !done.isCompleted) done.complete(d.address.address);
    }, onError: (_) {});
    final to = {'255.255.255.255'};
    try {
      for (final n in await NetworkInterface.list(type: InternetAddressType.IPv4)) {
        for (final a in n.addresses) {
          to.add('${a.address.substring(0, a.address.lastIndexOf('.'))}.255');
        }
      }
    } catch (_) {}
    for (final a in to) {
      try {
        u.send(utf8.encode('HT13?'), InternetAddress(a), findPort);
      } catch (_) {}
    }
    final r = await done.future.timeout(const Duration(seconds: 2), onTimeout: () => null);
    u.close();
    return r;
  }

  Future<void> _connect() async {
    if (_busy || _c != null || !_on) return;
    _busy = true;
    try {
      final saved = store.get('local', 'pair')?['addr'] as String? ?? '';
      final last = store.get('local', 'lastAddr')?['a'] as String?;
      String? ok;
      for (final f in [() async => saved.isEmpty ? null : saved, () async => last, _discover]) {
        final a = await f();
        if (a == null) continue;
        try {
          final h = a.contains(':') ? a : '$a:$port';
          final ws = await WebSocket.connect('ws://$h/ht13').timeout(const Duration(seconds: 4));
          await _handshake(ws);
          ok = a;
          break;
        } catch (e) {
          if (e is SecretBoxAuthenticationError) _st('Mã ghép nối không khớp');
        }
      }
      if (ok == null) {
        if (_c == null) _st('Chưa thấy máy tính trong mạng. Sẽ tự thử lại.');
      } else if (ok != last) {
        store.put('local', 'lastAddr', {'a': ok});
      }
    } catch (_) {
    } finally {
      _busy = false;
    }
  }

  Future<void> _handshake(WebSocket ws) async {
    final key = _key;
    if (key == null) return ws.close();
    ws.pingInterval = const Duration(seconds: 10);
    final mine = _rand(), it = StreamIterator<dynamic>(ws);
    ws.add(mine);
    Future<List<int>> next() async {
      if (!await it.moveNext().timeout(const Duration(seconds: 8))) throw const SocketException('đã đóng');
      return it.current as List<int>;
    }

    try {
      final theirs = await next();
      if (theirs.length != 16) throw const FormatException('bắt tay sai');
      final link = await SecureLink.create(key, isHost ? mine : theirs, isHost ? theirs : mine, host: isHost);
      final c = _Conn(ws, link);
      // Gói đầu tiên phải giải mã được bằng khóa ghép nối thì mới tin cậy phía bên kia.
      c.send({'t': 'hello', 'name': Platform.localHostname, 'os': Platform.operatingSystem, 'now': DateTime.now().millisecondsSinceEpoch});
      final h = await link.open(await next());
      if (h['t'] != 'hello') throw const FormatException('thiếu lời chào');
      await _c?.ws.close();
      _c = c;
      peerName = '${h['name']}';
      skew = Duration(milliseconds: (h['now'] as int) - DateTime.now().millisecondsSinceEpoch);
      _st('Đã kết nối với $peerName');
      _msg.add({'t': 'connected'});
      c.send({'t': 'sync', 'd': store.export()});
      unawaited(_pump(c, it));
    } catch (e) {
      if (e is SecretBoxAuthenticationError) _st('Có thiết bị dùng sai mã ghép nối, đã từ chối.');
      await ws.close();
      rethrow;
    }
  }

  Future<void> _pump(_Conn c, StreamIterator<dynamic> it) async {
    try {
      while (await it.moveNext()) {
        final m = await c.link.open(it.current as List<int>);
        if (m['t'] == 'sync') {
          store.merge(Rec.from(m['d'] as Map));
        } else {
          _msg.add(m);
        }
      }
    } catch (_) {
    } finally {
      await c.ws.close();
      if (identical(_c, c)) {
        _c = null;
        _msg.add({'t': 'disconnected'});
        _st(isHost ? 'Mất kết nối, đang chờ điện thoại' : 'Mất kết nối, đang thử lại');
      }
    }
  }

  bool send(Map m) {
    final c = _c;
    if (c == null) return false;
    c.send(m);
    return true;
  }

  void resync() => _c?.send({'t': 'sync', 'd': store.export()});

  static Future<List<String>> addresses() async => [
    for (final n in await NetworkInterface.list(type: InternetAddressType.IPv4))
      for (final a in n.addresses)
        if (!a.isLoopback) a.address,
  ];
}
