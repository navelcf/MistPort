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
