<div align="center">

# MistPort

**A private, lightweight Cloudflare Workers edge deployment & route optimization workbench**  
Built for Android and Windows: deploy your own Worker, manage preferred edge routes, benchmark real latency locally, and import configs into your favorite proxy clients in one clean app.

[![Build Android & Windows](https://github.com/navelcf/MistPort/actions/workflows/build-apk.yml/badge.svg)](https://github.com/navelcf/MistPort/actions/workflows/build-apk.yml)
![Platform](https://img.shields.io/badge/Platform-Android%20%7C%20Windows-2563EB?style=flat-square)
![Flutter](https://img.shields.io/badge/Flutter-3.50-02569B?logo=flutter&logoColor=white&style=flat-square)
![Privacy](https://img.shields.io/badge/Privacy-Local--First-16A34A?style=flat-square)

[简体中文](README.md) | **English**

[Download](#download) · [How It Works](#how-it-works) · [Quick Start](#quick-start) · [Supported Clients](#one-tap-client-import) · [Privacy & Security](#privacy--security) · [FAQ](#faq)

</div>

---

## What is MistPort?

**MistPort** is **not** a shared proxy service or relay provider. It is a local-first workbench that helps you **deploy and manage your own Cloudflare Worker node under your own free Cloudflare account**.

With a minimal-scope Cloudflare API Token:
1. MistPort talks **directly from your device to the official Cloudflare API**, deploying a transparent, open-source Worker script to your own account.
2. Pair your Worker with low-latency Cloudflare edge routes and run **real end-to-end concurrent latency benchmarks** directly from your local network.
3. Launch one-tap import into Clash Meta, v2rayNG, sing-box, FlClash, Clash Verge Rev, and more — or save `clash.yaml` for manual import.

Your Cloudflare API Token stays strictly in memory on your own device and **never passes through any third-party server**.

---

## Key Features

- **One-Click Worker Deployment**: Automatically inspects your Cloudflare accounts and hosted zones, generates a random UUID, deploys the clean Worker script, and binds your domain.
- **Flexible Domain Modes**:
  - **Custom Domain (443 TLS — Recommended)**: Automatic subdomain binding with full TLS encryption for maximum stability.
  - **Free `workers.dev` (Port 80 HTTP Fallback)**: Works out of the box even if you don't own a custom domain.
- **Multi-Account Worker Management**: Connect one or multiple Cloudflare accounts (automatic duplicate-account detection), automatically list only your MistPort node workers (keeping your other Cloudflare workers untouched), and switch, update in-place, or delete nodes anytime.
- **Built-in Fallback ProxyIP Toggle**: Enabled by default with multi-region community fallback pools and automatic failover so websites hosted behind Cloudflare also open smoothly (YouTube/Google remain direct); toggle off or enter custom ProxyIPs anytime.
- **Read-Only Shared Node Mode**: Got a hostname and UUID from a friend? Connect manually from the bottom link without an API Token (read-only: test and export without modifying the remote Worker).
- **Free Local End-to-End Speed Testing**: No fake ICMP ping — benchmarks real connectivity directly through your Worker from your current ISP, auto-sorts by lowest latency, and filters out dead routes on export.
- **Optional Cloud-Curated Route Pool**: All core features (deployment, default starter route, custom IPs/domains, local concurrent speed testing, and all export options) are **100% free with no Star required**. Star this repository on GitHub if you'd like to unlock our continuously refreshed multi-region cloud route pool.
- **One-Tap Proxy Client Import**: Deep-link import for popular Android and Windows proxy apps, plus `clash.yaml` export and bulk VLESS URI copying.
- **Clean, Adaptive UI**: Light / Dark / System appearance, 6 refined color palettes, automatic Chinese/English locale following, and responsive layouts for both phones and desktops.

---

## Download

Grab the latest release from [GitHub Releases](https://github.com/navelcf/MistPort/releases/latest):

| Platform | Package | Notes |
|---|---|---|
| **Android** | `mistport-android.apk` | Install directly; allow "Install unknown apps" when prompted |
| **Windows (x64)** | `mistport-windows-x64.zip` | Portable build — extract and run `MistPort.exe`, no installer required |

> Latest automated CI builds are also available under [Actions](https://github.com/navelcf/MistPort/actions).  
> iOS / iPadOS users can export `clash.yaml` (or copy VLESS links) and import them into Shadowrocket, Stash, or Loon.

---

## How It Works

```text
Your Device (Clash / v2rayNG / sing-box)
        │
        ▼  Connects via low-latency Cloudflare edge IP/domain (443 TLS or 80 WS)
Cloudflare Global Edge (Your Own Transparent Worker)
        │
        ▼  Validates your private 16-byte UUID before relaying
Target Websites (Google / YouTube / GitHub / etc.)
```

- **Why preferred edge routes?**  
  Direct routing to default edge IPs varies wildly across ISPs and peak hours. Selecting a clean Cloudflare edge entry point routes your traffic into Cloudflare's backbone with much lower latency and jitter.
- **Why local speed testing?**  
  Network latency depends heavily on your local carrier and region. MistPort runs concurrent end-to-end checks directly from your phone or PC to surface the truly fastest route for *your* connection.

---

## Quick Start

> **Prerequisite**: A free [Cloudflare account](https://dash.cloudflare.com/) (no credit card required for the Workers Free tier).

### 1. Create a Minimal-Scope Cloudflare API Token (1 min)

1. Sign in to the [Cloudflare Dashboard](https://dash.cloudflare.com/) → click your profile icon (top-right) → **My Profile** → **API Tokens**.
2. Click **Create Token**, then click **Use template** next to **Edit Cloudflare Workers**.
3. Configure resource scopes:
   - **Account Resources**: `Include → Your Account` (or `All accounts`).
   - **Zone Resources**: `Include → All zones from an account` (or `All zones` if you have no custom domains).
4. Click **Continue to summary → Create Token** and copy the generated token.

> An illustrated 5-step guide is also built right into the **Deploy** tab inside the app.

### 2. Deploy or Import Your Worker

1. Open MistPort and switch to the **Deploy** tab.
2. Paste your API Token and tap **Load Account & Zones**.
3. Choose a domain mode:
   - **Custom Domain (Best)**: Pick your hosted domain and a short subdomain prefix (e.g., `node`) to enable `443 TLS`.
   - **Free `workers.dev`**: Uses port `80` fallback with zero domain cost.
4. Tap **Deploy Worker** — MistPort uploads the script and configures routing automatically.
5. Already have a Worker? Switch to **Import Existing** and enter your hostname and UUID.

### 3. Manage Routes & Benchmark Speed

1. Open the **Nodes** tab. A default community starter route is ready out of the box.
2. Tap **`+`** in the top-right corner to add any custom Cloudflare preferred IP or domain.
3. *(Optional)* Tap **Cloud Routes** to authenticate with GitHub and star the repo, unlocking the refreshed cloud multi-region route pool.
4. Tap **Speed Test** (always free) to test all routes concurrently and rank the fastest one at the top.

### 4. Export & Connect

1. Switch to the **Export** tab (an orange banner reminds you whenever routes change so you don't forget to re-export).
2. Toggle **Export reachable routes only** to exclude timed-out entries automatically.
3. Tap your proxy client's icon for **one-tap import**, or save `clash.yaml` / copy all VLESS links.

---

## One-Tap Client Import

| Client | Platform | Import Method |
|---|---|---|
| **Clash Meta (CMFA)** | Android | One-tap deep link / `clash.yaml` |
| **v2rayNG** | Android | One-tap deep link / VLESS URI |
| **sing-box (SFA / VT)** | Android / Desktop | One-tap deep link |
| **Clash Mi** | Android / Desktop | One-tap deep link / `clash.yaml` |
| **FlClash** | Android / Windows | One-tap deep link / `clash.yaml` |
| **Clash Verge Rev** | Windows / Desktop | One-tap deep link / `clash.yaml` |
| **Clash Box** | Android / Desktop | One-tap deep link / `clash.yaml` |
| **Shadowrocket / Stash / Loon** | iOS / iPadOS | Manual import via `clash.yaml` or VLESS URI |

---

## Workbench Overview

| Tab | Purpose |
|---|---|
| **Nodes** | View active Worker domain & UUID (tap to copy), toggle `443 TLS / 80 HTTP`, check `200 OK` health, manage custom/cloud routes, and run local speed tests |
| **Deploy** | Built-in 5-step Token guide, one-click Cloudflare Worker deployment, or import an existing Worker |
| **Export** | One-tap proxy client import, dead-node filtering, `clash.yaml` export, VLESS copy, and live YAML preview |

---

## Privacy & Security

- **Open & Auditable Client**: Inspect every line of `flutter_app/` and `worker_template.js` directly in this repository.
- **Credentials Stay Strictly Local**: Added Cloudflare API Tokens are saved only in your device's private app directory so you can manage multiple accounts without re-pasting, talk directly to `https://api.cloudflare.com`, **never pass through third-party servers**, and can be removed locally with one tap.
- **Zero Telemetry & Zero Ads**: No analytics SDKs, no tracking, and no logging of your domains, UUIDs, or traffic.
- **You Own Your Infrastructure**: Your Worker runs in your own Cloudflare account and strictly authenticates every proxy session against your private 16-byte UUID. You can rotate the UUID or delete the Worker anytime in Cloudflare's dashboard.
- **Minimal GitHub Verification**: GitHub Device Flow is only used if you opt in to the Cloud Route Pool. OAuth tokens are never exposed in plaintext on the client.

---

## FAQ

<details>
<summary><b>Q1: Is MistPort free? Will Cloudflare charge me unexpectedly?</b></summary>

MistPort is completely free and open source. Cloudflare Workers' Free plan includes **100,000 requests per day** (counted per connection request, not gigabytes of video bandwidth — streaming a full video typically uses just a handful of WebSocket connections).  
As long as you stay on the Free plan, hitting the daily limit simply pauses responses until the next UTC day without any charges.
</details>

<details>
<summary><b>Q2: What if I forget my Worker's UUID?</b></summary>

1. MistPort saves your active Worker domain and UUID locally — just open the **Nodes** tab and tap the UUID to copy it.
2. On a new device, open the [Cloudflare Dashboard](https://dash.cloudflare.com/) → **Workers & Pages** → your Worker → **Settings → Variables and Secrets**, where `UUID` is stored as a readable variable.
</details>

<details>
<summary><b>Q3: Custom Domain (443 TLS) vs. Free <code>workers.dev</code> (Port 80)?</b></summary>

- **Custom Domain (443 TLS)** is strongly recommended whenever you have a domain on Cloudflare: full encryption and best reliability.
- **Free <code>workers.dev</code> (Port 80)** is ideal if you don't own a domain and want to get started for free right away.
</details>

<details>
<summary><b>Q4: After starring on GitHub, do I have to re-authorize frequently?</b></summary>

No. A single authorization remains valid long-term (365-day sliding renewal). You only need to re-verify if you revoke access on GitHub or clear app data. Unstarring pauses the cloud route pool, and re-starring restores it automatically on the next refresh without re-authorizing.
</details>

<details>
<summary><b>Q5: Why didn't route updates take effect in Clash / v2rayNG?</b></summary>

Proxy clients read the config snapshot you last imported. After refreshing cloud routes, editing custom IPs, or switching between `443 TLS` and `80 HTTP`, simply head to the **Export** tab and re-import.
</details>

<details>
<summary><b>Q6: Does uninstalling MistPort delete my deployed Worker?</b></summary>

No. Uninstalling only removes local app settings and cache. Your Cloudflare Worker and any configs already imported into Clash/v2rayNG will keep running until you delete them in Cloudflare's dashboard.
</details>

---

## Acknowledgements

Built on top of Cloudflare Workers and powered by community edge-routing insights. Proxy client icons belong to their respective authors and are used solely to identify one-tap import targets.

If MistPort helps you, please consider leaving a **Star** — and feel free to open an [Issue](https://github.com/navelcf/MistPort/issues) for bugs or feature requests!
