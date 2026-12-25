import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';

/// Cầu nối tới phần mã gốc (Kotlin trên Android, C++ trên Windows).
class Native {
  Native() {
    _ch.setMethodCallHandler((c) async => _ev.add({'t': c.method, ...?(c.arguments as Map?)}));
  }
  static const _ch = MethodChannel('hoctap13/native');
  final _ev = StreamController<Map>.broadcast();

  /// Sự kiện: call{state,source}, exit, blocked{app}, blockFailed{app}, face{state,confidence}, cameraError{message}.
  Stream<Map> get events => _ev.stream;
  static bool get supported => Platform.isAndroid || Platform.isWindows;

  bool get hasCamera => supported;

  Future<T?> call<T>(String m, [Map<String, Object?>? a]) async {
    if (!supported) return null;
    try {
      return await _ch.invokeMethod<T>(m, a);
    } on MissingPluginException {
      return null;
    }
  }

  Future<List<AppInfo>> apps() async => [
    for (final a in await call<List>('apps') ?? const [])
      AppInfo('${(a as Map)['id']}', '${a['name']}', a['calls'] == true),
  ];
  Future<Map> permissions() async => await call<Map>('permissions') ?? const {};
}

class AppInfo {
  const AppInfo(this.id, this.name, this.calls);
  final String id, name;

  /// Ứng dụng có gọi thoại/video: khóa nó có thể làm lỡ cuộc gọi trên máy tính.
  final bool calls;
}
