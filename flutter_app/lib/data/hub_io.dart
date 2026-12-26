import 'dart:convert';
import 'dart:io';

import '../config.dart';
import 'models.dart';

/// MistPort Cloud Hub 客户端（原生 dart:io 实现）。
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
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
    try {
      final req = await client.openUrl(method, Uri.parse('$_base$path'));
      req.headers.set(HttpHeaders.userAgentHeader, 'MistPort-App/1.0');
      if (bearerToken != null && bearerToken.isNotEmpty) {
        req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $bearerToken');
      }
      if (body != null) {
        final bytes = utf8.encode(jsonEncode(body));
        req.headers.contentType = ContentType.json;
        req.headers.contentLength = bytes.length;
        req.add(bytes);
      }
      final resp = await req.close().timeout(const Duration(seconds: 20));
      final text = await resp.transform(utf8.decoder).join();
      final decoded = jsonDecode(text) as Map<String, dynamic>;
      decoded['_http_status'] = resp.statusCode;
      return decoded;
    } finally {
      client.close(force: true);
    }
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
