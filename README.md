<div align="center">

# MistPort · 雾港

**私有、轻盈的 Cloudflare Workers 边缘节点部署与优选工作台**  
适用于 Android 与 Windows：把 Worker 部署、优选线路、本机真实测速与客户端一键导入，装进一个干净优雅的应用里。

[![Build Android & Windows](https://github.com/navelcf/MistPort/actions/workflows/build-apk.yml/badge.svg)](https://github.com/navelcf/MistPort/actions/workflows/build-apk.yml)
![Platform](https://img.shields.io/badge/平台-Android%20%7C%20Windows-2563EB?style=flat-square)
![Flutter](https://img.shields.io/badge/Flutter-3.50-02569B?logo=flutter&logoColor=white&style=flat-square)
![Privacy](https://img.shields.io/badge/隐私-纯本地直连-16A34A?style=flat-square)

**简体中文** | [English](README_EN.md)

[下载安装](#下载安装) · [工作原理](#工作原理) · [保姆级上手教程](#保姆级上手教程) · [客户端支持](#一键导入支持矩阵) · [隐私与安全](#隐私与安全) · [常见问题](#常见问题)

</div>

---

## 这是什么？

**MistPort（雾港）** 不是共享机场，也不是中转服务器，而是一款**帮助你在自己的 Cloudflare 免费账号下，一键部署并管理专属边缘节点**的可视化工作台。

你只需在本地填入自己申请的最小权限 Cloudflare API Token：
1. 应用在**本机直接调用 Cloudflare 官方 API**，把开源透明的 Worker 脚本部署到你自己的账号下；
2. 为你的节点搭配高速 Cloudflare 优选线路，并用手机/电脑**本机并发测速**挑出当前运营商下最快的线路；
3. 一键唤起导入 Clash Meta / v2rayNG / sing-box / FlClash 等主流客户端，或保存 `clash.yaml` 立即使用。

你的 Cloudflare Token 和节点密钥**全程只留在你自己的设备上，不经过任何第三方服务器**。

---

## 核心特性

- **一键部署你的专属 Worker**：自动识别 Cloudflare 账户与托管域名，自动生成随机 UUID、上传透明脚本并完成绑定，告别手动复制粘贴代码与折腾命令行。
- **支持两种域名接入模式**：
  - **自定义域名（443 TLS，最稳推荐）**：自动绑定子域名并启用完整 TLS 加密，抗干扰能力强。
  - **免费 `workers.dev`（80 HTTP 回落）**：没有自己的域名也能免费开箱即用。
- **多 Cloudflare 账号与节点管理台**：支持添加多个 Cloudflare 账号分类管理（同账号自动去重），自动拉取并筛选你账号下的 MistPort 节点（屏蔽其他业务 Worker 防误删），支持随时一键切换、原地修改（如开关反代兜底、更换域名）或删除节点。
- **内置反代兜底开关（ProxyIP）**：默认开启多组公益反代兜底池并支持自动故障切换，轻松打开同样套了 Cloudflare CDN 的网站（看 YouTube / Google 仍优先直连不降速），也支持自由关闭或自定义填写。
- **无 Token 只读接入**：朋友分享了节点域名和 UUID？底部支持无 Token 手动接入，仅限测速与导出，不会触碰对方账号。
- **本机真实端到端并发测速（永久免费）**：不靠虚假的 ICMP Ping，而是直接在本机通过你的真实节点并发检测连通延迟，自动把最快线路排到首位，导出时可一键过滤超时节点。
- **可选云端精选优选线路**：基础功能（默认公益起步线路、自定义添加 IP/域名、本机并发测速、全部导出方式）**永久免费无限制**；如果你懒得自己到处找优选 IP，可点亮 GitHub Star 解锁持续自动筛活的云端多地区精选线路库。
- **主流代理客户端一键唤起导入**：内置多客户端协议适配，手机与桌面点一下图标直接导入配置；同时支持保存 `clash.yaml` 与复制全部 VLESS 链接。
- **精致轻盈的界面体验**：默认纯净浅色，支持浅色 / 深色 / 跟随系统、6 套低饱和主题配色、跟随系统自动切换中英文双语，自适应手机与桌面窗口。

---

## 下载安装

前往 [GitHub Releases](https://github.com/navelcf/MistPort/releases/latest) 下载对应平台的最新安装包：

| 平台 | 文件名 | 安装说明 |
|---|---|---|
| **Android** | `mistport-android.apk` | 直接点击安装；首次安装请在系统提示中允许「安装未知来源应用」 |
| **Windows (x64)** | `mistport-windows-x64.zip` | 绿色便携版，解压到任意目录后双击 `MistPort.exe` 即可运行，无需安装 |

> 也可以在仓库顶部的 [Actions](https://github.com/navelcf/MistPort/actions) 页面获取最新一次自动构建的产物。  
> iOS / iPadOS 用户可通过任意端导出 `clash.yaml`，再导入 Shadowrocket / Stash / Loon 等客户端使用。

---

## 工作原理

```text
你的手机 / 电脑（Clash / v2rayNG / sing-box）
        │
        ▼  通过低延迟的 Cloudflare 优选 IP/域名接入（443 TLS 或 80 WS）
Cloudflare 全球边缘节点（运行在你自己账号下的透明 Worker）
        │
        ▼  核验你的专属 16 字节 UUID 后转发
目标网站（Google / YouTube / GitHub 等）
```

- **为什么需要「优选线路」？**  
  默认直连域名在国内不同运营商（电信 / 联通 / 移动）下的路由质量差异很大，搭配优选 IP/域名可以让你的流量优先从延迟最低、丢包最少的 Cloudflare 边缘入口进入，再经 Cloudflare 骨干网络路由到你的 Worker，速度与稳定性会大幅提升。
- **为什么需要「本机测速」？**  
  同一条线路在不同城市、不同宽带、不同时间段的真实体感完全不同。MistPort 的本机并发测速直接从你当前网络环境发起端到端探测，结果最贴近你的真实网速。

---

## 保姆级上手教程

> **前置准备**：只需一个免费的 [Cloudflare 账号](https://dash.cloudflare.com/)（注册完全免费，不需要绑卡即可使用 Workers 免费额度）。

### 第一步：申请最小权限 Cloudflare API Token（1 分钟）

1. 登录 [Cloudflare 控制台](https://dash.cloudflare.com/)，点击右上角头像 → **我的个人资料（My Profile）** → 左侧 **API 令牌（API Tokens）**。
2. 点击 **创建令牌（Create Token）**，找到 **编辑 Cloudflare Workers（Edit Cloudflare Workers）** 模板并点击右侧「使用模板」。
3. 在权限配置页面中：
   - **账户资源（Account Resources）**：选择「包括 → 你的账户（或所有账户）」。
   - **区域资源（Zone Resources）**：如果你有托管在 Cloudflare 的域名，选择「包括 → 账户的所有区域」；如果没有域名，选择「包括 → 所有区域」即可。
4. 点击 **继续以显示摘要 → 创建令牌**，复制页面显示的 Token（只显示一次，可在 App 内直接使用）。

> App 的「部署」页顶部内置了带图文细节的 **5 步申请教程**，随时可以点开对照操作。

### 第二步：一键部署（或导入已有节点）

1. 打开 MistPort，切到底部 **部署** 页。
2. 粘贴刚才复制的 API Token，点击 **读取账号与域名**。
3. 选择你的接入方式：
   - **有自己的域名（强烈推荐）**：选择「自定义域名 (最稳)」，填一个简短前缀（如 `node`），会自动启用 `443 TLS`。
   - **没有域名**：选择「免费 `workers.dev`」，默认走 `80 HTTP` 回落（避免 `workers.dev` 的 443 SNI 干扰）。
4. 点击 **一键部署 Worker**，等待几秒即自动完成代码上传与路由绑定。
5. 如果你以前已经部署过 Worker，直接切换到 **导入已有节点**，填入域名和 UUID 即可接管。

### 第三步：优选线路与本机测速

1. 回到 **节点** 页，默认已内置 1 条高质量公益起步线路，可直接开箱使用。
2. 你可以点击右上角 **`+`** 自由添加自己收集的优选 IP 或域名。
3. *(可选)* 点击 **云端优选**，按提示用 GitHub 授权并点亮一颗免费 Star，即可拉取持续更新的云端多地区精选线路库（感觉变慢时随时点「刷新优选」即可）。
4. 点击 **并发测速**（永久免费），等待几秒即可看到每条线路在你当前网络下的真实延迟，软件会自动把最快的排到第一名。

### 第四步：导出到你的代理客户端

1. 切到底部 **导出** 页（节点或线路更新后会有黄色横幅提醒你重新导出生效）。
2. 建议开启 **仅导出测速可用的节点**，自动剔除超时死节点。
3. 点击你手机或电脑上安装的客户端图标直接**一键唤起导入**；或者点击 **保存 `clash.yaml` 配置文件** / **复制全部 VLESS** 手动导入。

---

## 一键导入支持矩阵

| 客户端 | 适用平台 | 导入方式 |
|---|---|---|
| **Clash Meta (CMFA)** | Android | App 内一键唤起导入 / `clash.yaml` |
| **v2rayNG** | Android | App 内一键唤起导入 / 复制 VLESS |
| **sing-box (SFA / VT)** | Android / 桌面 | App 内一键唤起导入 |
| **Clash Mi** | Android / 桌面 | App 内一键唤起导入 / `clash.yaml` |
| **FlClash** | Android / Windows | App 内一键唤起导入 / `clash.yaml` |
| **Clash Verge Rev** | Windows / 桌面 | App 内一键唤起导入 / `clash.yaml` |
| **Clash Box** | Android / 桌面 | App 内一键唤起导入 / `clash.yaml` |
| **Shadowrocket / Stash / Loon** | iOS / iPadOS | 导出 `clash.yaml` 或复制 VLESS 手动导入 |

---

## 三个工作台页面一览

| 页面 | 主要功能 |
|---|---|
| **节点** | 查看当前主力节点与 UUID（点击即复制）、切换 `443 TLS / 80 HTTP`、检测 Worker `200 OK`、增删优选线路、刷新云端优选、本机并发测速 |
| **部署** | 新手 5 步 Token 教程、一键部署 Worker 并自动绑定域名、或直接导入已有 Worker 节点 |
| **导出** | 一键唤起主流客户端导入、过滤超时节点、保存 `clash.yaml`、复制 Clash YAML / 全部 VLESS 链接与实时预览 |

---

## 隐私与安全

- **客户端源码完全公开透明**：你可以直接审查 `flutter_app/` 与 `worker_template.js` 的全部代码。
- **Cloudflare 凭据零上传、仅存本机私有目录**：添加的 Cloudflare API Token 仅保存在你当前设备的应用私有目录（用于下次打开直接管理多个账号下的节点），直连 `https://api.cloudflare.com`，**绝不经过或上传到任何第三方服务器**，且可随时一键移除账号彻底清除本机 Token。
- **无统计、无广告、无埋点**：不集成任何第三方分析或广告 SDK，不收集你的节点地址、UUID 或上网记录。
- **节点完全归属你本人**：Worker 运行在你自己的 Cloudflare 账号下，且强制校验你的专属 16 字节 UUID，他人无法蹭用你的代理流量；你随时可以在 Cloudflare 后台停用、更换 UUID 或删除该 Worker。
- **最小化 GitHub Star 验证**：仅在你需要解锁「云端精选优选线路」时才会用到 GitHub Device Flow；GitHub 访问令牌仅以密文形式受服务端密钥保护，永不明文暴露。

---

## 常见问题

<details>
<summary><b>Q1：MistPort 收费吗？用 Cloudflare 会不会偷偷扣费？</b></summary>

MistPort 客户端完全免费开源。Cloudflare Workers 免费套餐每天提供 **10 万次请求**（注意是按连接请求次数计费，不是按视频流量 GB 计费，看一整条 YouTube 视频通常只占寥寥几次 WebSocket 连接，个人日常极难用完）。  
如果你没有主动升级到 Workers 付费计划，达到免费上限后只会暂时暂停响应，次日 UTC 0 点自动恢复，**不会产生任何扣费**。
</details>

<details>
<summary><b>Q2：忘记自己节点的 UUID 了怎么办？</b></summary>

1. 只要没有卸载或清空 App 数据，打开 MistPort **节点**页就能直接看到当前主力节点的 UUID，点一下即可复制。
2. 即使换了设备，也可以登录 [Cloudflare 控制台](https://dash.cloudflare.com/) → **Workers 和 Pages** → 点开你的 Worker → **设置 → 变量和机密**，里面名为 `UUID` 的明文变量就是你的连接密码。
</details>

<details>
<summary><b>Q3：自定义域名（443 TLS）和免费 <code>workers.dev</code>（80 HTTP）怎么选？</b></summary>

- **有自己的域名 → 强烈推荐绑定自定义域名（443 TLS）**：全程加密，国内绝大多数网络环境下最稳定、兼容性最好。
- **没有域名 → 选免费 <code>workers.dev</code>（80 HTTP）**：因为 `*.workers.dev` 的 443 端口在国内通常受阻断影响，关闭 TLS 走 80 端口回落即可顺畅连通。
</details>

<details>
<summary><b>Q4：点 Star 解锁云端精选后，需要反复重新授权吗？</b></summary>

不需要。授权一次长期有效（365 天滑动续期，无需重复登录）；只有在 GitHub 主动撤销授权或清空本机 App 数据后才需要重新验证。如果取消 Star，云端精选池会暂停更新，重新点回 Star 后下次刷新即可自动恢复，无需重新授权。  
*(注：不点 Star 也可以永久免费使用部署、默认起步线路、自定义优选 IP、本机并发测速和全部导出功能。)*
</details>

<details>
<summary><b>Q5：为什么刷新了新的优选节点后，代理软件里没生效？</b></summary>

代理客户端（Clash / v2rayNG 等）使用的是你上次导入的静态配置。每当你在 MistPort 里刷新了云端优选、增删了节点、或切换了 `443 TLS / 80 HTTP` 后，请切到 **导出** 页重新一键导入或保存覆盖配置即可生效。
</details>

<details>
<summary><b>Q6：卸载 App 会把我已经部署的节点删掉吗？</b></summary>

不会。卸载只会清除本机保存的缓存与设置；你已经部署在 Cloudflare 账号里的 Worker 和已导入到 Clash 等客户端里的节点配置仍会继续正常工作，你可随时去 Cloudflare 后台管理。
</details>

---

## 致谢

感谢 Cloudflare Workers 平台及开源社区提供的优质基础设施与公共优选线路资源。文中及应用内展示的代理客户端图标版权归各客户端原作者所有，此处仅用于快捷导入标识。

如果 MistPort 帮到了你，欢迎点一颗免费的 **Star** 支持项目持续维护，遇到问题或建议也欢迎随时提交 [Issue](https://github.com/navelcf/MistPort/issues)！
