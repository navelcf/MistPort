import 'dart:convert';
import 'dart:js_interop';

@JS('window.localStorage')
external _JsStorage get _storage;

extension type _JsStorage._(JSObject _) implements JSObject {
  external JSString? getItem(JSString key);
  external void setItem(JSString key, JSString value);
}

/// Web 预览端持久化缓存（基于浏览器 localStorage）。
class LocalCache {
  static const _key = 'mistport_cache_v1';

  Future<Map<String, dynamic>> read() async {
    try {
      final raw = _storage.getItem(_key.toJS)?.toDart;
      if (raw == null || raw.isEmpty) return {};
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return {};
    }
  }

  Future<void> write(Map<String, dynamic> data) async {
    try {
      _storage.setItem(_key.toJS, jsonEncode(data).toJS);
    } catch (_) {}
  }
}
