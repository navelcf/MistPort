<div align="center">

# MistPort · 雾港

**私有、轻盈的 Cloudflare Workers 边缘节点管理与优选工作台**  
适用于 Android 与 Windows：把多账号 Worker 管理、新旧节点自动升级、优选线路、本机真实测速与代理客户端一键导入，装进一个干净优雅的应用里。

[![Build Android & Windows](https://github.com/navelcf/MistPort/actions/workflows/build-apk.yml/badge.svg)](https://github.com/navelcf/MistPort/actions/workflows/build-apk.yml)
![Platform](https://img.shields.io/badge/平台-Android%20%7C%20Windows-2563EB?style=flat-square)
![Flutter](https://img.shields.io/badge/Flutter-3.50-02569B?logo=flutter&logoColor=white&style=flat-square)
![Privacy](https://img.shields.io/badge/隐私-纯本地直连-16A34A?style=flat-square)

**简体中文** | [English](README_EN.md)

[下载安装](#下载安装) · [工作原理](#工作原理) · [保姆级上手教程](#保姆级上手教程) · [客户端支持](#一键导入支持矩阵) · [隐私与安全](#隐私与安全) · [常见问题](#常见问题)

</div>

---

## 这是什么？

**MistPort（雾港）** 不是共享机场，也不是中转服务器，而是一款**帮助你在自己的 Cloudflare 免费账号下，可视化部署、修改、升级与管理专属边缘节点**的本地工作台。

你只需在本机填入自己申请的最小权限 Cloudflare API Token：
1. 应用在**本机直接调用 Cloudflare 官方 API**，自动管理你账号下的 MistPort 节点（只识别 MistPort 节点，不碰你账号里其他用途的 Worker）；
2. 为你的节点搭配高速 Cloudflare 优选线路，并用手机/电脑**本机并发测速**挑出当前宽带/运营商下最快的入口；
3. 一键唤起导入 Clash Meta / v2rayNG / sing-box / FlClash 等主流客户端，或保存本地 `clash.yaml` 立即使用。

你的 Cloudflare API Token 和节点密钥**全程只保存在你自己的设备本地，不经过任何第三方服务器**。

---

## 核心特性

- **多 Cloudflare 账号与 Worker 全生命周期管理台**：
  - 支持添加并切换多个 Cloudflare 账号（同账号自动去重并更新 Token），分类管理每个账号下的节点；
  - 支持**新建节点、原地修改（换域名、改 UUID、开关反代兜底）、二次确认删除**，严格只认显式 `MISTPORT=1` 标记节点，绝不误伤账号里的其他业务 Worker；
  - **旧版节点自动无感升级**：导入 Token 或覆盖安装新版 App 首次打开时，自动检测账号下脚本版本落后的 MistPort 节点并原地平滑升级脚本，**完整保留原有 UUID、ProxyIP、额外明文变量与域名绑定**；若检测到自定义机密或 KV/D1 等不可回写资源绑定则自动跳过升级并提示。
- **支持两种域名接入模式，并内置完整前置引导**：
  - **自定义域名（443 TLS 加密，最稳推荐）**：全程伪装为标准 HTTPS，抗干扰最强，现代设备硬件加密几乎零降速；内置 3 步域名接入教程。
  - **免费 `workers.dev`（80 HTTP）**：无需买域名也能免费开箱即用，内置新账号自动初始化功能（绝大部分新账号无需手动进后台开通）。
- **内置 4 组多地区公益反代兜底（ProxyIP）**：默认开启并支持自动故障切换，轻松打开同样套了 Cloudflare CDN 的网站（访问 YouTube / Google 仍优先直连不降速），也可自由关闭或自定义填写。
- **底部无 Token 只读接入**：朋友分享了节点域名和 UUID？部署页底部保留低调的「无 API Token 手动接入」入口，可直接测速与导出配置，不会触碰对方 Cloudflare 账号。
- **本机真实端到端并发测速（永久免费）**：不靠虚假的 ICMP Ping，而是直接在本机通过你的真实节点并发检测连通延迟，自动把最快线路排到首位，导出时可一键过滤超时节点。
- **可选云端精选优选线路**：基础功能（默认公益起步线路、自定义添加 IP/域名、本机并发测速、全部导出方式）**永久免费无限制**；如果你不知道节点从哪找，可点亮 GitHub Star 解锁持续自动筛活的云端多地区精选线路库。
- **主流客户端深度适配与一键导入**：
  - 支持一键唤起 Clash Meta / v2rayNG / sing-box / FlClash / Clash Mi / Clash Verge Rev 等主流客户端，内置 Android 短时前台保活服务防国产 ROM 后台冻结；
  - Clash YAML 已自动适配防 X（推特）加载卡死（关闭 Worker 不支持的普通 UDP、秒拒 QUIC UDP/443 回退 TCP、内置防污染 `fake-ip` DNS 与标准 Chrome 请求头）；
  - 同时支持免权限保存 `Download/MistPort/clash.yaml` 与复制全部 VLESS 链接。
- **应用内检查更新与精致界面**：右上角公告弹窗支持一键检测 GitHub 最新版本并查看中文更新日志；默认纯净浅色，支持浅色 / 深色 / 跟随系统、6 套低饱和主题配色及中英文自动跟随系统。

---

## 下载安装

前往 [GitHub Releases](https://github.com/navelcf/MistPort/releases/latest) 下载对应平台的最新安装包（也可以在 App 右上角「小铃铛 → 检查更新」直达最新版）：

| 平台 | 文件名 | 安装说明 |
|---|---|---|
| **Android** | `mistport-android.apk` | 直接点击安装；首次安装请在系统提示中允许「安装未知来源应用」 |
| **Windows (x64)** | `mistport-windows-x64.zip` | 绿色便携版，解压到任意目录后双击 `MistPort.exe` 即可运行，无需安装 |

> 也可以在仓库顶部的 [Actions](https://github.com/navelcf/MistPort/actions) 页面获取最新一次自动构建产物。  
> iOS / iPadOS 用户可通过任意端导出 `clash.yaml` 或复制 VLESS 链接，导入 Shadowrocket / Stash / Loon 等客户端使用。

---

## 工作原理

```text
你的手机 / 电脑（Clash Meta / v2rayNG / sing-box）
        │
        ▼  通过低延迟的 Cloudflare 优选 IP/域名接入（443 TLS 或 80 WS）
Cloudflare 全球边缘节点（运行在你自己账号下的透明 Worker）
        │
        ▼  核验你的专属 16 字节 UUID 后直连转发（同套 CF 站点自动走反代兜底）
目标网站（Google / YouTube / X / GitHub 等）
```

- **什么是「优选节点」？**  
  默认直连域名在国内不同运营商（电信 / 联通 / 移动）下的路由质量差异很大。搭配优选 IP/域名可以让你的流量优先从延迟最低、丢包最少的 Cloudflare 边缘入口进入，再经 Cloudflare 骨干网络路由到你的 Worker，网速与稳定性会大幅提升。
- **自己没有优选 IP 怎么办？**  
  完全不用操心！软件已内置 1 条免费公益起步线路开箱即用；如果你自己知道好用的节点，点「优选节点」右上角 **`+`** 即可手动添加；如果不知道，点击「云端优选」即可直接获取我们持续测速准备好的优质节点。

---

## 保姆级上手教程

> **前置准备**：只需一个免费的 [Cloudflare 账号](https://dash.cloudflare.com/)（注册完全免费，不需要绑卡即可使用 Workers 免费额度）。

### 第一步：申请最小权限 Cloudflare API Token（1 分钟）

1. 登录 [Cloudflare 控制台](https://dash.cloudflare.com/)，点击右上角 **头像 → 设置（Settings）**，在 **General（常规）** 页面可以把界面语言切换为 **简体中文**，后面操作更清晰。
2. 在左侧菜单找到 **「API 凭据（API Credentials）」**，点击展开下拉菜单并选中 **「API 令牌（API Tokens）」**，点击蓝色按钮 **「创建令牌（Create Token）」**。
3. 在创建页面中：
   - **令牌名称**：随便填一个好记的名字（例如 `MistPort`）；
   - **策略**：直接点选 **「编辑 Cloudflare Workers」**（新版后台已取消老版“使用模板”按钮）；
   - **账户策略（Account）**：选择「包括 → 你的账户（或所有账户）」；
   - **区域策略（Zone，即托管域名）**：有自己的域名选「特定区域 → 你的域名」或「所有区域」；**如果没有域名、只用免费 `workers.dev`**，请务必改成「所有区域」（或删掉区域策略），不要停留在空的「特定区域」否则会报红框无法提交；
   - **用户策略 / 过期时间 / IP 过滤**：如出现用户策略保持默认即可，其余留默认。
4. 点击右下角 **「继续以显示摘要」→「创建令牌」**，立刻复制页面上只显示一次的 Token。

> App 的「部署」页内置了完整的 **5 步申请教程** 与 **自定义域名 3 步前置教程**，随时可点开对照。  
> **新账号提示**：全新注册的 Cloudflare 账号常规需点开一次左侧「计算 → Workers 和 Pages」；MistPort 已内置自动初始化，平时无需手动操作，只有弹窗提示需要初始化时再去点开一次即可。

### 第二步：添加账号并管理 / 部署你的节点

1. 打开 MistPort，切到底部 **部署** 页，粘贴你的 API Token 并添加账号（可添加多个账号随时切换）。
2. **如果你是老用户（账号里已有 MistPort 节点）**：
   - App 会自动列出你账号下现有的 MistPort 节点，发现旧版脚本还会**自动平滑升级到最新内核**（UUID 与域名不变），并自动接管最新节点。
   - 点击任意节点的编辑图标可随时**原地修改**（如开关反代兜底、更换自定义域名/免费域名、切换 443/80），点击垃圾桶可安全删除。
3. **如果你是新用户（账号下还没有节点）**：
   - 点击 **新建节点**，选择接入方式：
     - **自定义域名（最稳，推荐 443 TLS）**：前提是已将域名改 NS 托管到 Cloudflare（可点页内 3 步教程查看），填一个简短子域名前缀（如 `node`）即可自动绑定。
     - **免费 `workers.dev`（推荐 80 HTTP）**：无需域名，关闭 443 TLS 走 80 端口避开 `workers.dev` 的 SNI 阻断。
   - **反代兜底（ProxyIP）**：默认开启内置 4 组公益兜底池即可（能打开同样套了 CF 的网站，且看 YouTube/Google 不降速）。
   - 点击 **一键部署 Worker**，几秒即可完成部署。
4. *(可选)* 如果你没有 Cloudflare 账号，只是使用朋友分享给你的节点，直接点部署页最底部的 **「没有 API Token？手动接入他人分享的节点」**，填入域名与 UUID 即可只读接入。

### 第三步：优选线路与本机测速

1. 回到 **节点** 页，可查看当前主力节点、一键复制 UUID、切换 `443 TLS / 80 HTTP`、点「检测 200 OK」确认节点是否健康。
2. 在「优选节点」卡片中：
   - 默认已内置 1 条公益起步线路，可直接开箱使用；
   - 有自己的优选 IP/域名可点右上角 **`+`** 添加；
   - *(可选)* 点击 **云端优选**，按提示用 GitHub 授权并点亮一颗免费 Star，即可拉取云端多地区精选线路库（感觉变慢时随时点「刷新优选」）。
3. 点击 **并发测速**（永久免费），等待几秒即可看到每条线路在你当前网络下的真实延迟，软件会自动把最快的排到第一名。

### 第四步：导出到你的代理客户端

1. 切到底部 **导出** 页（每当刷新优选、改端口或增删节点后，顶部会有提醒横幅提示重新导出）。
2. 建议开启 **仅导出测速可用的节点**，自动剔除超时死节点。
3. 点击手机或电脑上安装的客户端图标直接**一键唤起导入**（如 Clash Meta、v2rayNG、sing-box 等）；也可以点 **保存 `clash.yaml` 配置文件**（Android 自动存到 `Download/MistPort/clash.yaml`）手动导入。
4. **Clash Meta 实战小贴士**：
   - 导入前建议先将 Clash Meta 留在后台，并将 MistPort 的系统「省电策略」设为「无限制」（防止后台传配置时被国产系统冻结报 `EOF`）；若点按钮未自动切过去，手动切回 Clash Meta 即可，配置已经发送过去了。
   - 保存并启动代理后，建议在 Clash 的 **代理** 页点一下**右上角小闪电测速**，挑选一个有绿色延迟的可用节点使用（不同运营商/时间段下部分节点可能在 HTTPS 测速时超时为空，换一条有延迟的即可）。

---

## 一键导入支持矩阵

| 客户端 | 适用平台 | 导入方式 |
|---|---|---|
| **Clash Meta (CMFA)** | Android | 一键唤起导入（内置 QUIC 防卡死与 DNS 优化） / `clash.yaml` |
| **v2rayNG** | Android | 一键唤起导入 / 复制 VLESS |
| **sing-box (SFA / VT)** | Android / 桌面 | 一键唤起导入 |
| **Clash Mi** | Android / 桌面 | 一键唤起导入 / `clash.yaml` |
| **FlClash** | Android / Windows | 一键唤起导入 / `clash.yaml` |
| **Clash Verge Rev** | Windows / 桌面 | 一键唤起导入 / `clash.yaml` |
| **Clash Box** | Android / 桌面 | 一键唤起导入 / `clash.yaml` |
| **Shadowrocket / Stash / Loon** | iOS / iPadOS | 导出 `clash.yaml` 或复制 VLESS 手动导入 |

---

## 三个工作台页面一览

| 页面 | 主要功能 |
|---|---|
| **节点** | 查看主力节点与 UUID（点击即复制）、切换 `443 TLS / 80 HTTP`、检测 Worker `200 OK`、查看优选节点说明（`?`）、增删自定义线路、刷新云端优选、本机并发测速 |
| **部署** | 多 Cloudflare 账号管理台、新建/原地修改/删除 MistPort 节点、导入自动升级旧版 Worker、新版 5 步 Token 教程、自定义域名 3 步教程、底部无 Token 只读接入 |
| **导出** | 一键唤起主流客户端导入、过滤超时节点、免权限保存 `Download/MistPort/clash.yaml`、复制 Clash YAML / 全部 VLESS 链接 |

---

## 隐私与安全

- **客户端源码完全公开透明**：你可以直接审查 `flutter_app/` 与 `worker_template.js` 的全部代码。
- **Cloudflare 凭据零上传、平台级加密落盘**：添加的 Cloudflare API Token 与会话凭据仅保存在你当前设备的应用私有目录，并通过平台原生加密保护（Windows DPAPI 绑定当前用户 / Android KeyStore AES-256-GCM），直连 `https://api.cloudflare.com`，**绝不经过或上传到任何第三方服务器**，且可随时一键移除账号彻底清除。
- **无统计、无广告、无埋点**：不集成任何第三方分析或广告 SDK，不收集你的节点地址、UUID 或上网记录。
- **节点完全归属你本人**：Worker 运行在你自己的 Cloudflare 账号下，且强制校验你的专属 16 字节 UUID，他人无法蹭用你的代理流量；你随时可以在 App 内或 Cloudflare 后台停用、更换 UUID 或删除该 Worker。
- **最小化 GitHub Star 验证**：仅在你需要解锁「云端精选优选线路」时才会用到 GitHub Device Flow；GitHub 访问令牌永不明文回传客户端。

---

## 常见问题

<details>
<summary><b>Q1：MistPort 收费吗？用 Cloudflare 会不会偷偷扣费？</b></summary>

MistPort 客户端完全免费开源。Cloudflare Workers 免费套餐每天提供 **10 万次请求**（按连接请求次数计费，**不按视频流量 GB 计费**，看一整条高清视频通常只占寥寥几次 WebSocket 连接，个人日常极难用完）。  
只要未主动升级到 Workers 付费计划，达到免费上限后只会暂时暂停响应，次日北京时间早 8:00 自动重置，**绝不会自动扣费**。
</details>

<details>
<summary><b>Q2：443 TLS 加密和 80 HTTP 未加密有什么区别？开 443 会降速吗？</b></summary>

- **443 加密（自定义域名推荐）**：外层全程伪装成标准 HTTPS，抗干扰能力最强；现代手机/电脑均有硬件加密加速，**体感几乎零降速**。
- **80 未加密（免费 `workers.dev` 专用）**：外层走明文 WebSocket 以绕过 `workers.dev` 的 443 SNI 阻断（访问 Google/YouTube/X 等 HTTPS 网站时内层数据依然有网站自带的加密），但部分严格校园网或公司 Wi-Fi 可能干扰 80 端口；另外自定义域名在 Cloudflare 默认开启「始终使用 HTTPS」，切到 80 会返回 301 重定向，因此自定义域名请始终开启 443 TLS。
</details>

<details>
<summary><b>Q3：用自定义域名（443 TLS）时，v2rayNG 连不上怎么办？</b></summary>

Cloudflare 自定义域名默认开启「浏览器完整性检查（Browser Integrity Check）」，会拦截没有标准浏览器 `User-Agent` 的 WebSocket 握手。  
- **Clash Meta / sing-box**：MistPort 已在生成的配置中自动补全标准 Chrome `User-Agent`，开箱直通；
- **v2rayNG**：由于标准 `vless://` 分享链接协议不支持自定义 `User-Agent`，如遇自定义域名无法连通，登录 Cloudflare 后台进入你的域名 → **安全性 → 设置**，关闭 **浏览器完整性检查（Browser Integrity Check）** 即可秒通。
</details>

<details>
<summary><b>Q4：忘记自己节点的 UUID 了怎么办？</b></summary>

1. 打开 MistPort **节点**页即可直接看到当前主力节点的 UUID，点击即复制；
2. 换手机或重装后，只需在 **部署** 页重新填入你的 Cloudflare API Token，App 会自动把你账号下所有 MistPort 节点的 UUID 读出来（并顺手升级旧版脚本）；
3. 也可以随时登录 [Cloudflare 控制台](https://dash.cloudflare.com/) → **Workers 和 Pages** → 点开你的 Worker → **设置 → 变量和机密**，查看明文变量 `UUID`。
</details>

<details>
<summary><b>Q5：点 Star 解锁云端精选后，需要反复重新授权吗？</b></summary>

不需要。授权一次长期有效（365 天滑动续期，无需重复登录）；只有在 GitHub 主动撤销授权或清空本机 App 数据后才需要重新验证。如果取消 Star，云端精选池会暂停更新，重新点回 Star 后下次刷新即可自动恢复，无需重新授权。  
*(注：不点 Star 也可以永久免费使用部署、默认起步线路、自定义优选 IP、本机并发测速和全部导出功能。)*
</details>

<details>
<summary><b>Q6：为什么刷新了新的优选节点或修改了端口，代理软件里没生效？</b></summary>

代理客户端（Clash / v2rayNG 等）使用的是你上次导入的静态配置。每当你在 MistPort 里刷新了云端优选、增删了节点、或切换了 `443 TLS / 80 HTTP` 后，请切到 **导出** 页重新一键导入或保存覆盖配置即可生效。
</details>

<details>
<summary><b>Q7：卸载 App 会把我已经部署的节点删掉吗？</b></summary>

不会。卸载只会清除本机保存的缓存与设置；你已经部署在 Cloudflare 账号里的 Worker 和已导入到 Clash / v2rayNG 等客户端里的配置仍会继续正常工作。
</details>

<details>
<summary><b>Q8：为什么 YouTube / X 等网站都能打开，但 TikTok 打不开？</b></summary>

TikTok 风控非常特殊，通常由以下两层原因导致，与节点本身是否故障无关：
1. **手机 App 锁大陆 SIM 卡**：只要手机插着中国大陆 SIM 卡（移动/联通/电信），官方正版 TikTok App 默认直接黑屏或提示无网络。可先用手机**浏览器访问 `https://www.tiktok.com` 网页版**验证——如果网页版能看，说明节点本身正常，纯粹是 App 锁卡。
2. **Cloudflare 就近落地香港机房 / 机房 IP 风控**：TikTok 已全面封禁香港 IP，而国内连接 Cloudflare 优选节点时经常自动就近路由到香港（HKG）数据中心，导致连网页版也打不开。可在 Clash 点小闪电切换其他非香港落地（如美西/日/新）节点尝试；若重度使用 TikTok，Cloudflare 免费机房共享 IP 天生容易触发风控，通常需要专门的非香港住宅/原生 IP 线路。
</details>

---

## 致谢

感谢 Cloudflare Workers 平台及开源社区提供的优质基础设施与公共优选线路资源。文中及应用内展示的代理客户端图标版权归各客户端原作者所有，此处仅用于快捷导入标识。

如果 MistPort 帮到了你，欢迎点一颗免费的 **Star** 支持项目持续维护，遇到问题或建议也欢迎随时提交 [Issue](https://github.com/navelcf/MistPort/issues)！
