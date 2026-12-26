export 'release_checker_io.dart'
    if (dart.library.js_interop) 'release_checker_web.dart';

/// GitHub Release 最新版本信息。
class AppReleaseInfo {
  const AppReleaseInfo({
    required this.version,
    required this.tagName,
    required this.notes,
    required this.htmlUrl,
    required this.publishedAt,
  });

  final String version;
  final String tagName;
  final String notes;
  final String htmlUrl;
  final String publishedAt;
}

/// 比较两个语义版本号（例如 "1.0.8" vs "1.0.7"）：前者更大返回 >0，相等返回 0，更小返回 <0。
int compareAppVersions(String a, String b) {
  List<int> parse(String raw) {
    final cleaned = raw.trim().replaceFirst(RegExp(r'^[vV]'), '').split('+').first.split('-').first;
    final parts = cleaned.split('.');
    return [
      for (var i = 0; i < 3; i++)
        i < parts.length ? (int.tryParse(parts[i]) ?? 0) : 0,
    ];
  }

  final pa = parse(a);
  final pb = parse(b);
  for (var i = 0; i < 3; i++) {
    if (pa[i] != pb[i]) return pa[i].compareTo(pb[i]);
  }
  return 0;
}
