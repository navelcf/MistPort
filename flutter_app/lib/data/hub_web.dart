import 'dart:convert';
import 'dart:js_interop';

import '../config.dart';
import 'models.dart';

@JS('fetch')
external JSPromise<_JsHubResp> _hubFetch(JSString url, _JsHubInit init);

extension type _JsHubInit._(JSObject _) implements JSObject {
  external factory _JsHubInit({
    String method,
    JSAny? headers,
    String? body,
  });
}

extension type _JsHubResp._(JSObject _) implements JSObject {
  external int get status;
  external JSPromise<JSString> text();
}

/// MistPort Cloud Hub 客户端（Chrome Web 预览实现，Hub Worker 已开启 CORS 直连）。
class HubService {
  String get _base => AppConfig.hubBaseUrl.trim().replaceAll(RegExp(r'/+$'), '');

  Future<Map<String, dynamic>> _call(
    String method,
    String path, {
    Map<String, dynamic>? body,
    String? bearerToken,
  }) async {
    if (_base.isEmpty) {
      throw StateError('Hub URL not configured');
    }
    final headers = <String, String>{};
    if (body != null) headers['Content-Type'] = 'application/json';
    if (bearerToken != null && bearerToken.isNotEmpty) {
      headers['Authorization'] = 'Bearer $bearerToken';
    }
    final resp = await _hubFetch(
      '$_base$path'.toJS,
      _JsHubInit(
        method: method,
        headers: headers.jsify(),
        body: body != null ? jsonEncode(body) : null,
      ),
    ).toDart;
    final text = (await resp.text().toDart).toDart;
    final decoded = jsonDecode(text) as Map<String, dynamic>;
    decoded['_http_status'] = resp.status;
    return decoded;
  }

  Future<DeviceAuthSession> requestDeviceCode() async {
    final data = await _call('POST', '/auth/device-code');
    if (data['ok'] != true) {
      throw StateError((data['error'] ?? 'Failed to request device code').toString());
    }
    final expiresIn = (data['expires_in'] as num?)?.toInt() ?? 900;
    return DeviceAuthSession(
      deviceCode: data['device_code'].toString(),
      userCode: data['user_code'].toString(),
      verificationUri: (data['verification_uri'] ?? 'https://github.com/login/device').toString(),
      expiresIn: expiresIn,
      interval: (data['interval'] as num?)?.toInt() ?? 5,
      scope: (data['scope'] ?? 'read:user').toString(),
      expiresAt: DateTime.now().add(Duration(seconds: expiresIn)),
    );
  }

  Future<CloudVerifyResult> verifyStar({
    String deviceCode = '',
    String sessionToken = '',
    bool manual = false,
  }) async {
    final data = await _call(
      'POST',
      '/auth/verify-star',
      body: {
        if (deviceCode.isNotEmpty) 'device_code': deviceCode,
        if (sessionToken.isNotEmpty) 'session_token': sessionToken,
        if (manual) 'manual': true,
      },
    );
    return _parseVerify(data, fallbackToken: sessionToken);
  }

  Future<CloudVerifyResult> fetchPresets(String sessionToken) async {
    final data = await _call('GET', '/api/presets', bearerToken: sessionToken);
    return _parseVerify(data, fallbackToken: sessionToken);
  }

  CloudVerifyResult parseVerifyResponse(
    Map<String, dynamic> data, {
    String fallbackToken = '',
  }) {
    final rawNodes = (data['nodes'] as List?) ?? const [];
    final nodes = [
      for (final item in rawNodes)
        if (item is Map<String, dynamic>) PreferEntry.fromJson(item),
    ];
    final status = data['_http_status'];
    return CloudVerifyResult(
      ok: data['ok'] == true,
      starred: data['starred'] == true,
      pending: data['pending'] == true,
      slowDown: data['slow_down'] == true || status == 429,
      expired: data['expired'] == true || status == 401,
      notStarred: data['not_starred'] == true || status == 403,
      sessionToken: (data['session_token'] ?? fallbackToken).toString(),
      updatedAt: (data['updated_at'] ?? '').toString(),
      nodes: nodes,
      error: (data['error'] ?? '').toString(),
      errorCode: (data['error_code'] ?? '').toString(),
    );
  }

  CloudVerifyResult _parseVerify(
    Map<String, dynamic> data, {
    String fallbackToken = '',
  }) =>
      parseVerifyResponse(data, fallbackToken: fallbackToken);
}
