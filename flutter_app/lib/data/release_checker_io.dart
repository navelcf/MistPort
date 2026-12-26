import 'dart:convert';
import 'dart:io';

import '../config.dart';
import 'release_checker.dart';

/// 从 GitHub Releases API 拉取 MistPort 最新版本信息（Android / Windows 原生实现）。
Future<AppReleaseInfo?> fetchLatestRelease() async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
  try {
    final req = await client.getUrl(Uri.parse(AppConfig.githubLatestReleaseApi));
    req.headers.set(HttpHeaders.acceptHeader, 'application/vnd.github+json');
    req.headers.set(HttpHeaders.userAgentHeader, 'MistPort/${AppConfig.appVersion}');
    final resp = await req.close().timeout(const Duration(seconds: 10));
    if (resp.statusCode != 200) return null;
    final text = await resp.transform(utf8.decoder).join();
    final json = jsonDecode(text) as Map<String, dynamic>;
    final tag = (json['tag_name'] ?? '').toString().trim();
    if (tag.isEmpty) return null;
    final ver = tag.replaceFirst(RegExp(r'^[vV]'), '');
    return AppReleaseInfo(
      version: ver,
      tagName: tag,
      notes: (json['body'] ?? '').toString().trim(),
      htmlUrl: (json['html_url'] ?? AppConfig.githubReleasesUrl).toString(),
      publishedAt: (json['published_at'] ?? '').toString(),
    );
  } catch (_) {
    return null;
  } finally {
    client.close(force: true);
  }
}
