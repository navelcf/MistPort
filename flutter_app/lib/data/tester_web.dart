import 'models.dart';
import 'web_bridge.dart';

/// Chrome Web 预览模式测速实现：调用本地 127.0.0.1:8765 (app.py) 完成真实 TCP/TLS 检测。
class TesterService {
  Future<HealthResult> checkWorkerHealth({
    required String host,
    required String preferText,
    required bool useTls,
  }) async {
    try {
      final data = await postLocalBridge('/api/check-worker', {
        'host': host,
        'prefer_text': preferText,
        'use_tls': useTls,
      });
      return HealthResult(
        ok: data['ok'] == true,
        statusCode: (data['status_code'] as num?)?.toInt() ?? 0,
        via: (data['via'] ?? '').toString(),
        latencyMs: (data['latency_ms'] as num?)?.toInt(),
        diagnosis: (data['diagnosis'] ?? '检测完成').toString(),
      );
    } catch (e) {
      return HealthResult(ok: false, statusCode: 0, diagnosis: e.toString());
    }
  }

  Future<List<SpeedResult>> speedtestNodes({
    required String host,
    required String userUuid,
    required String preferText,
    required bool useTls,
  }) async {
    final data = await postLocalBridge('/api/speedtest', {
      'host': host,
      'uuid': userUuid,
      'prefer_text': preferText,
      'use_tls': useTls,
    });
    final list = (data['results'] as List?) ?? const [];
    return [
      for (final item in list)
        SpeedResult(
          address: item['address'].toString(),
          port: (item['port'] as num).toInt(),
          remark: item['remark'].toString(),
          ip: (item['ip'] ?? '').toString(),
          ok: item['ok'] == true,
          latencyMs: (item['latency_ms'] as num?)?.toInt(),
          detail: (item['detail'] ?? '').toString(),
        ),
    ];
  }
}
