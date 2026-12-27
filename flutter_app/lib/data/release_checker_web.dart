import 'dart:convert';
import 'dart:js_interop';

import '../config.dart';
import 'release_checker.dart';

@JS('fetch')
external JSPromise<_JsRelResp> _relFetch(JSString url, _JsRelInit init);

extension type _JsRelInit._(JSObject _) implements JSObject {
  external factory _JsRelInit({String method, JSAny? headers});
}

extension type _JsRelResp._(JSObject _) implements JSObject {
  external int get status;
  external JSPromise<JSString> text();
}

/// 从 GitHub Releases API 拉取 MistPort 最新版本信息（Chrome Web 预览实现）。
Future<AppReleaseInfo?> fetchLatestRelease() async {
  try {
    final resp = await _relFetch(
      AppConfig.githubLatestReleaseApi.toJS,
      _JsRelInit(
        method: 'GET',
        headers: {'Accept': 'application/vnd.github+json'}.jsify(),
      ),
    ).toDart;
    if (resp.status != 200) return null;
    final text = (await resp.text().toDart).toDart;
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
  }
}

/// 拉取远端动态公告（Web 预览实现）。
Future<RemoteNotice?> fetchRemoteNotice() async {
  final urls = <String>[
    if (AppConfig.hubNoticeUrl.isNotEmpty) AppConfig.hubNoticeUrl,
    if (AppConfig.remoteNoticeUrl.isNotEmpty) AppConfig.remoteNoticeUrl,
  ];
  for (final url in urls) {
    try {
      final resp = await _relFetch(
        url.toJS,
        _JsRelInit(
          method: 'GET',
          headers: {'Accept': 'application/json'}.jsify(),
        ),
      ).toDart;
      if (resp.status != 200) continue;
      final text = (await resp.text().toDart).toDart;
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
}
