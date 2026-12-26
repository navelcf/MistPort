# flutter_app（MistPort 客户端）

这是 MistPort 的 Flutter 工程目录，完整介绍、下载、使用流程、Cloud Hub 部署和常见问题请看仓库根目录的 [README](../README.md)。

## 本地开发

```bash
cd flutter_app
flutter pub get
flutter analyze
flutter test
flutter run -d chrome          # 需要先在仓库根目录运行 `python app.py --no-browser`（仅 Chrome 预览需要）
flutter build apk --release    # 需要 Android SDK
flutter build windows --release # 需要 Windows + Visual Studio C++ 桌面工作负载
```

## 常用配置

- `lib/config.dart`：`githubRepoUrl`（GitHub 仓库主页）、`hubBaseUrl`（可选 Cloud Hub Worker 域名）
- `assets/worker_template.js`：App 一键部署到自己 Cloudflare 账号的 Worker 模板
- 自动打包由仓库根目录的 `.github/workflows/build-apk.yml` 完成（Android APK + Windows 便携版 ZIP）
