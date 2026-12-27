/// MistPort 全局品牌与开源仓库配置（后续只需改这里即可切换为你自己的仓库与公告源）。
library;

abstract final class AppConfig {
  static const appName = 'MistPort';
  static const appSubtitle = '雾港 · Cloudflare 边缘节点工作台';
  static const appVersion = '1.1.1';

  /// 内置 worker_template.js 模板代号；每次修改 Worker 内核脚本时递增，
  /// 导入 API Token 时将自动识别并平滑升级旧版节点（保留原有 UUID、ProxyIP 与域名绑定）。
  static const workerTemplateVersion = '2';

  /// 你的 GitHub 仓库主页（点击「去 GitHub 点 Star」和反馈时会跳转到这里）
  static const githubRepoUrl = 'https://github.com/navelcf/MistPort';

  /// GitHub Issues 页面
  static const githubIssuesUrl = '$githubRepoUrl/issues';

  /// GitHub Releases 下载页与最新版本检测接口
  static const githubReleasesUrl = '$githubRepoUrl/releases';
  static const githubLatestReleaseApi =
      'https://api.github.com/repos/navelcf/MistPort/releases/latest';

  /// 云端精选服务地址（留空时仅使用本地默认线路与自选线路）
  static const hubBaseUrl = 'https://hub.thestewardly.com';

  static bool get isHubConfigured => hubBaseUrl.trim().isNotEmpty;

  /// 可选：专用联系邮箱（留空则公告弹窗里只展示 GitHub Issues，更保护隐私）
  static const contactEmail = '';

  /// 远端动态公告 JSON 地址（直接编辑仓库根目录 notice.json 即可实时下发给所有用户，无需发新版）：
  /// 优先经由 Hub 同域边缘缓存拉取（国内直连稳连），失败自动回退 GitHub Raw。
  static const remoteNoticeUrl =
      'https://raw.githubusercontent.com/navelcf/MistPort/main/notice.json';

  static String get hubNoticeUrl =>
      isHubConfigured ? '${hubBaseUrl.trim().replaceAll(RegExp(r'/+$'), '')}/api/notice' : '';

  /// 内置离线默认公告（无远端公告或断网时展示）
  static const defaultNoticeTitle = '欢迎使用 MistPort 雾港 v1.0';
  static const defaultNoticeDate = '2026-12-26';
  static const defaultNoticeItems = [
    '纯本地直连 Cloudflare 官方 API，零第三方服务器，不收集任何 Token。',
    '内置 1 个默认高速优选域名，支持随时手动添加、删除与管理你自己的优选 IP。',
    '前往 GitHub 点一颗免费 Star，即可解锁「多地区精选优选节点库」与「端到端并发测速」。',
    '遇到任何问题或想要新功能，欢迎直接前往 GitHub 提交 Issue 反馈。',
  ];
}
