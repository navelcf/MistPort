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

/// 远端动态公告内容（可在 GitHub 仓库根目录 notice.json 随时编辑生效，无需发新版）。
class RemoteNotice {
  const RemoteNotice({
    required this.id,
    required this.date,
    required this.title,
    required this.titleEn,
    required this.items,
    required this.itemsEn,
  });

  final String id;
  final String date;
  final String title;
  final String titleEn;
  final List<String> items;
  final List<String> itemsEn;

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date,
        'title': title,
        'title_en': titleEn,
        'items': items,
        'items_en': itemsEn,
      };

  static RemoteNotice? tryParse(Map<String, dynamic> json) {
    final id = (json['id'] ?? json['date'] ?? '').toString().trim();
    final title = (json['title'] ?? '').toString().trim();
    final rawItems = json['items'];
    final items = rawItems is List
        ? rawItems.map((e) => e.toString().trim()).where((e) => e.isNotEmpty).toList()
        : <String>[];
    if (title.isEmpty && items.isEmpty) return null;

    final titleEn = (json['title_en'] ?? '').toString().trim();
    final rawItemsEn = json['items_en'];
    final itemsEn = rawItemsEn is List
        ? rawItemsEn.map((e) => e.toString().trim()).where((e) => e.isNotEmpty).toList()
        : <String>[];

    return RemoteNotice(
      id: id.isNotEmpty ? id : 'remote',
      date: (json['date'] ?? '').toString().trim(),
      title: title,
      titleEn: titleEn.isNotEmpty ? titleEn : title,
      items: items,
      itemsEn: itemsEn.isNotEmpty ? itemsEn : items,
    );
  }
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
