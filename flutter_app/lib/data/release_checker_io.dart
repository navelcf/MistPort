import 'dart:convert';
import 'dart:io';

import '../config.dart';
import 'release_checker.dart';

/// 从 GitHub Releases 拉取 MistPort 最新版本信息（Android / Windows 原生实现）：
/// 1. 优先查官方 REST API（可拿到完整中文更新日志）；
/// 2. 若因代理共享 IP 触发 403 限流或异常，自动无感回退到 `github.com/.../releases/latest` JSON 端点（不受 60 次/小时限流）。
Future<AppReleaseInfo?> fetchLatestRelease() async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
  try {
    // 通道 1：api.github.com（带完整更新日志）
    try {
      final req = await client.getUrl(Uri.parse(AppConfig.githubLatestReleaseApi));
      req.headers.set(HttpHeaders.acceptHeader, 'application/vnd.github+json');
      req.headers.set(HttpHeaders.userAgentHeader, 'MistPort/${AppConfig.appVersion}');
      final resp = await req.close().timeout(const Duration(seconds: 8));
      if (resp.statusCode == 200) {
        final text = await resp.transform(utf8.decoder).join();
        final json = jsonDecode(text) as Map<String, dynamic>;
        final tag = (json['tag_name'] ?? '').toString().trim();
        if (tag.isNotEmpty) {
          final ver = tag.replaceFirst(RegExp(r'^[vV]'), '');
          return AppReleaseInfo(
            version: ver,
            tagName: tag,
            notes: (json['body'] ?? '').toString().trim(),
            htmlUrl: (json['html_url'] ?? AppConfig.githubReleasesUrl).toString(),
            publishedAt: (json['published_at'] ?? '').toString(),
          );
        }
      } else {
        await resp.drain<void>();
      }
    } catch (_) {}

    // 通道 2：github.com/releases/latest（Accept: application/json，免共享 IP 限流）
    final fallbackUrl = '${AppConfig.githubReleasesUrl}/latest';
    final req2 = await client.getUrl(Uri.parse(fallbackUrl));
    req2.headers.set(HttpHeaders.acceptHeader, 'application/json');
    req2.headers.set(HttpHeaders.userAgentHeader, 'MistPort/${AppConfig.appVersion}');
    final resp2 = await req2.close().timeout(const Duration(seconds: 8));
    if (resp2.statusCode != 200) return null;
    final text2 = await resp2.transform(utf8.decoder).join();
    final json2 = jsonDecode(text2) as Map<String, dynamic>;
    final tag2 = (json2['tag_name'] ?? '').toString().trim();
    if (tag2.isEmpty) return null;
    final ver2 = tag2.replaceFirst(RegExp(r'^[vV]'), '');
    return AppReleaseInfo(
      version: ver2,
      tagName: tag2,
      notes: '',
      htmlUrl: '${AppConfig.githubReleasesUrl}/tag/$tag2',
      publishedAt: '',
    );
  } catch (_) {
    return null;
  } finally {
    client.close(force: true);
  }
}

/// 拉取远端动态公告（优先走 Hub 边缘缓存实现国内直连秒开，失败自动回退 GitHub Raw）。
Future<RemoteNotice?> fetchRemoteNotice() async {
  final urls = <String>[
    if (AppConfig.hubNoticeUrl.isNotEmpty) AppConfig.hubNoticeUrl,
    if (AppConfig.remoteNoticeUrl.isNotEmpty) AppConfig.remoteNoticeUrl,
  ];
  if (urls.isEmpty) return null;

  final client = HttpClient()..connectionTimeout = const Duration(seconds: 6);
  try {
    for (final url in urls) {
      try {
        final req = await client.getUrl(Uri.parse(url));
        req.headers.set(HttpHeaders.acceptHeader, 'application/json');
        req.headers.set(HttpHeaders.userAgentHeader, 'MistPort/${AppConfig.appVersion}');
        final resp = await req.close().timeout(const Duration(seconds: 6));
        if (resp.statusCode != 200) {
          await resp.drain<void>();
          continue;
        }
        final text = await resp.transform(utf8.decoder).join();
        final decoded = jsonDecode(text);
        if (decoded is Map<String, dynamic>) {
          final parsed = RemoteNotice.tryParse(decoded);
          if (parsed != null) return parsed;
        }
      } catch (_) {
        continue;
      }
    }
    return null;
  } finally {
    client.close(force: true);
  }
}
