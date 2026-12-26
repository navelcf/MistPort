<div align="center">

# MistPort

**A private, lightweight Cloudflare Workers edge deployment & route optimization workbench**  
Built for Android and Windows: manage multiple Cloudflare accounts, auto-upgrade legacy Worker scripts, benchmark real edge latency locally, and import configs into your favorite proxy clients in one clean app.

[![Build Android & Windows](https://github.com/navelcf/MistPort/actions/workflows/build-apk.yml/badge.svg)](https://github.com/navelcf/MistPort/actions/workflows/build-apk.yml)
![Platform](https://img.shields.io/badge/Platform-Android%20%7C%20Windows-2563EB?style=flat-square)
![Flutter](https://img.shields.io/badge/Flutter-3.50-02569B?logo=flutter&logoColor=white&style=flat-square)
![Privacy](https://img.shields.io/badge/Privacy-Local--First-16A34A?style=flat-square)

[简体中文](README.md) | **English**

[Download](#download) · [How It Works](#how-it-works) · [Quick Start](#quick-start) · [Supported Clients](#one-tap-client-import) · [Privacy & Security](#privacy--security) · [FAQ](#faq)

</div>

---

## What is MistPort?

**MistPort** is **not** a shared proxy service or relay provider. It is a local-first workbench that helps you **deploy, update, and manage your own Cloudflare Worker nodes under your own free Cloudflare accounts**.

With a minimal-scope Cloudflare API Token:
1. MistPort talks **directly from your device to the official Cloudflare API**, managing only your MistPort Worker nodes (keeping your other Cloudflare workers completely untouched).
2. Pair your Worker with low-latency Cloudflare edge routes and run **real end-to-end concurrent latency benchmarks** directly from your local network.
3. Launch one-tap import into Clash Meta, v2rayNG, sing-box, FlClash, Clash Verge Rev, and more — or save `clash.yaml` for manual import.

Your Cloudflare API Token and UUIDs stay strictly on your own device and **never pass through any third-party server**.

---

## Key Features

- **Multi-Account Worker Lifecycle Manager**:
  - Connect and switch between multiple Cloudflare accounts (automatic duplicate-account deduplication);
  - Create new Workers, edit existing nodes in place (switch domain mode, change UUID, toggle fallback ProxyIP), or delete nodes safely — strictly matching explicit `MISTPORT=1` nodes so other workers are never touched;
  - **Automatic In-Place Kernel Upgrades**: On API Token import or first launch after an in-place app upgrade, MistPort detects older MistPort Worker scripts and smoothly upgrades them while **preserving your UUID, ProxyIP, extra plain-text variables, and custom domain bindings** (automatically skipping any worker with custom secret/resource bindings).
- **Two Flexible Domain Modes + Built-in Guides**:
  - **Custom Domain (443 TLS — Recommended)**: Full HTTPS disguise with negligible hardware-accelerated overhead; includes a built-in 3-step domain onboarding guide.
  - **Free `workers.dev` (Port 80 HTTP)**: Zero-cost setup with automatic `workers.dev` subdomain initialization for brand-new Cloudflare accounts.
- **Built-in Multi-Region Fallback ProxyIP Pool**: Enabled by default with 4 community fallback pools and automatic failover so websites hosted behind Cloudflare open smoothly (YouTube/Google remain direct); toggle off or enter custom ProxyIPs anytime.
- **Read-Only Shared Node Mode**: Got a hostname and UUID from a friend? Use the subtle footer link on the Deploy tab to connect without an API Token (read-only: benchmark and export without touching the remote Worker).
- **Free Local End-to-End Speed Testing**: No fake ICMP ping — benchmarks real connectivity directly through your Worker from your current ISP, auto-sorts by lowest latency, and filters out dead routes on export.
- **Optional Cloud-Curated Route Pool**: All core features (deployment, default starter route, custom IPs/domains, local concurrent speed testing, and all export options) are **100% free with no Star required**. Star this repo on GitHub to unlock our continuously refreshed multi-region cloud route pool.
- **Deep Proxy Client Integration**:
  - One-tap deep-link import for Clash Meta, v2rayNG, sing-box, FlClash, Clash Mi, Clash Verge Rev, and more, backed by an Android short foreground transfer service to prevent background socket freezes;
  - Generated Clash YAML automatically disables unsupported non-DNS UDP, rejects QUIC (UDP/443) to prevent X/Twitter feed stalls, includes `fake-ip` anti-poisoning DNS, and sets a standard Chrome `User-Agent`;
  - Also supports permissionless saving to `Download/MistPort/clash.yaml` on Android and bulk VLESS URI copying.
- **In-App Update Checker & Clean UI**: Check for the latest GitHub Release and view release notes directly from the top-right announcement sheet; supports Light / Dark / System themes, 6 refined color palettes, and automatic Chinese/English localization.

---

## Download

Grab the latest release from [GitHub Releases](https://github.com/navelcf/MistPort/releases/latest) (or tap the top-right bell icon → **Check Update** inside MistPort):

| Platform | Package | Notes |
|---|---|---|
| **Android** | `mistport-android.apk` | Install directly; allow "Install unknown apps" when prompted |
| **Windows (x64)** | `mistport-windows-x64.zip` | Portable build — extract and run `MistPort.exe`, no installer required |

> Latest automated CI builds are also available under [Actions](https://github.com/navelcf/MistPort/actions).  
> iOS / iPadOS users can export `clash.yaml` (or copy VLESS links) and import them into Shadowrocket, Stash, or Loon.

---

## How It Works

```text
Your Device (Clash Meta / v2rayNG / sing-box)
        │
        ▼  Connects via low-latency Cloudflare edge IP/domain (443 TLS or 80 WS)
Cloudflare Global Edge (Your Own Transparent Worker)
        │
        ▼  Validates your private 16-byte UUID before relaying (auto fallback for CF-hosted sites)
Target Websites (Google / YouTube / X / GitHub / etc.)
```

- **What are Preferred Edge Routes?**  
  Direct routing to default edge IPs varies wildly across ISPs and peak hours. Selecting a clean Cloudflare edge entry point routes your traffic into Cloudflare's backbone with much lower latency and jitter.
- **Don't have preferred IPs of your own?**  
  No worries — MistPort ships with a free starter route out of the box. Tap **`+`** next to Preferred Nodes if you want to add your own IPs/domains, or tap **Cloud Routes** to pull verified multi-region routes prepared for you.

---

## Quick Start

> **Prerequisite**: A free [Cloudflare account](https://dash.cloudflare.com/) (no credit card required for the Workers Free tier).

### 1. Create a Minimal-Scope Cloudflare API Token (1 min)

1. Sign in to the [Cloudflare Dashboard](https://dash.cloudflare.com/) → click your avatar (top-right) → **Settings / Profile** (you can switch interface language under **General** if preferred).
2. In the left sidebar, expand **API Credentials** → select **API Tokens** → click **Create Token**.
3. Configure the token:
   - **Token Name**: Anything recognizable (e.g., `MistPort`).
   - **Policy**: Directly select **Edit Cloudflare Workers** (the newer dashboard no longer uses a separate "Use template" button).
   - **Account Resources**: `Include → Your Account` (or `All accounts`).
   - **Zone Resources**: If you own a domain on Cloudflare, pick `Specific zone → your domain` (or `All zones`). If you have **no custom domain** and only use free `workers.dev`, switch to `All zones` (or delete the Zone policy card) so the form won't show a validation error.
   - Leave User policy (if shown), TTL (`No expiration`), and IP filtering at defaults.
4. Click **Continue to summary → Create Token** and copy the generated token (shown once).

> Both the **5-step Token Guide** and the **3-step Custom Domain Guide** are built right into the **Deploy** tab.  
> **Brand-new accounts**: MistPort automatically initializes `workers.dev` subdomains for new accounts; you only need to visit **Compute → Workers & Pages** once manually if prompted.

### 2. Connect Account & Manage / Deploy Workers

1. Open MistPort, go to the **Deploy** tab, and paste your API Token to add your Cloudflare account.
2. **Existing MistPort users**: Your MistPort Workers appear automatically; outdated scripts are smoothly upgraded in place without changing your UUID or domain, and the latest node is automatically selected if none is active. Tap the edit or delete icon on any card anytime.
3. **New users**: Tap **New Node** and pick your domain mode:
   - **Custom Domain (443 TLS — Best)**: Choose your hosted zone and a short subdomain prefix (e.g., `node`).
   - **Free `workers.dev` (Port 80 HTTP)**: Disable 443 TLS to use port 80 fallback with zero domain cost.
   - Keep **Fallback ProxyIP** enabled (built-in 4-pool failover) for best compatibility with Cloudflare-hosted sites.
   - Tap **Deploy Worker**.
4. *(Optional)* Using a node shared by a friend? Tap **"No API Token? Connect a shared node manually"** at the bottom of the Deploy tab to enter the hostname and UUID in read-only mode.

### 3. Manage Preferred Routes & Benchmark Speed

1. Open the **Nodes** tab to view your active domain/UUID (tap to copy), toggle `443 TLS / 80 HTTP`, run a `200 OK` health check, or tap **`?`** next to Preferred Nodes for a quick explanation.
2. Tap **`+`** to add your own preferred IPs/domains, or *(optional)* tap **Cloud Routes** to verify a GitHub Star and fetch regularly updated multi-region routes.
3. Tap **Speed Test** (always free) to test all routes concurrently and rank the fastest one at the top.

### 4. Export & Connect

1. Switch to the **Export** tab (a banner reminds you whenever routes or TLS settings change).
2. Enable **Export reachable routes only** to automatically exclude timed-out entries.
3. Tap your proxy client's icon for **one-tap import**, or save `clash.yaml` (`Download/MistPort/clash.yaml` on Android) / copy all VLESS links.
4. **Clash Meta Tips**:
   - Keep Clash Meta running in the background and set MistPort's battery optimization to **Unrestricted** to prevent background socket freezes (`EOF`). If Android does not auto-switch, simply switch back to Clash Meta manually — the config has already been sent.
   - After saving and starting Clash, tap the **lightning icon** in the Proxies tab to run an HTTPS latency test and pick a working node with latency.

---

## One-Tap Client Import

| Client | Platform | Import Method |
|---|---|---|
| **Clash Meta (CMFA)** | Android | One-tap deep link (QUIC-safe + DNS ready) / `clash.yaml` |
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
| **Nodes** | View active domain & UUID (tap to copy), toggle `443 TLS / 80 HTTP`, check `200 OK` health, read route help (`?`), manage custom/cloud routes, and run local speed tests |
| **Deploy** | Multi-account Cloudflare manager, create/edit/delete MistPort nodes, auto-upgrade legacy scripts, updated 5-step Token guide, 3-step custom domain guide, and read-only shared node footer |
| **Export** | One-tap proxy client import, dead-node filtering, permissionless `clash.yaml` saving, and VLESS URI copying |

---

## Privacy & Security

- **Open & Auditable Client**: Inspect every line of `flutter_app/` and `worker_template.js` directly in this repository.
- **Credentials Encrypted Locally & Never Uploaded**: Added Cloudflare API Tokens and session tokens are stored strictly in your device's private app directory using OS-native encryption (Windows DPAPI per-user / Android KeyStore AES-256-GCM), talk directly to `https://api.cloudflare.com`, **never pass through third-party servers**, and can be removed locally with one tap.
- **Zero Telemetry & Zero Ads**: No analytics SDKs, no tracking, and no logging of your domains, UUIDs, or traffic.
- **You Own Your Infrastructure**: Your Worker runs in your own Cloudflare account and strictly authenticates every proxy session against your private 16-byte UUID. You can rotate the UUID or delete the Worker anytime.
- **Minimal GitHub Verification**: GitHub Device Flow is only used if you opt in to the Cloud Route Pool. OAuth tokens are never exposed in plaintext on the client.

---

## FAQ

<details>
<summary><b>Q1: Is MistPort free? Will Cloudflare charge me unexpectedly?</b></summary>

MistPort is completely free and open source. Cloudflare Workers' Free plan includes **100,000 requests per day** (counted per connection request, **not** gigabytes of video bandwidth — streaming a full video typically uses just a handful of WebSocket connections).  
As long as you stay on the Free plan, hitting the daily limit simply pauses responses until the next UTC day without any charges.
</details>

<details>
<summary><b>Q2: What is the difference between 443 TLS and Port 80 HTTP? Does TLS slow down speeds?</b></summary>

- **443 TLS (Recommended for Custom Domains)**: Wraps the tunnel in standard HTTPS for the best resilience; hardware crypto acceleration on modern devices makes speed overhead virtually zero.
- **Port 80 HTTP (For Free `workers.dev`)**: Uses plain WebSocket to bypass SNI blocking on `*.workers.dev` (HTTPS websites you visit remain end-to-end encrypted inside the tunnel). Because custom domains on Cloudflare enable "Always Use HTTPS" by default, always keep 443 TLS enabled for custom domains.
</details>

<details>
<summary><b>Q3: v2rayNG cannot connect through my Custom Domain (443 TLS)?</b></summary>

Cloudflare custom domains enable **Browser Integrity Check** by default, which can reject WebSocket handshakes without a browser `User-Agent`.  
- **Clash Meta / sing-box**: MistPort automatically adds a standard Chrome `User-Agent` header in generated configs.
- **v2rayNG**: Standard `vless://` URIs do not support custom `User-Agent` headers. Simply open your domain in Cloudflare Dashboard → **Security → Settings** and turn off **Browser Integrity Check**.
</details>

<details>
<summary><b>Q4: What if I forget my Worker's UUID?</b></summary>

1. Open the **Nodes** tab and tap the UUID to copy it.
2. On a new device, simply paste your Cloudflare API Token in the **Deploy** tab — MistPort automatically reads all your MistPort Workers and their UUIDs (and upgrades outdated scripts).
3. You can also check **Workers & Pages → your Worker → Settings → Variables and Secrets → `UUID`** in the Cloudflare Dashboard.
</details>

<details>
<summary><b>Q5: After starring on GitHub, do I have to re-authorize frequently?</b></summary>

No. A single authorization remains valid long-term (365-day sliding renewal). You only need to re-verify if you revoke access on GitHub or clear app data. Unstarring pauses the cloud route pool, and re-starring restores it automatically on the next refresh without re-authorizing.
</details>

<details>
<summary><b>Q6: Why didn't route updates take effect in Clash / v2rayNG?</b></summary>

Proxy clients read the config snapshot you last imported. After refreshing cloud routes, editing custom IPs, or switching between `443 TLS` and `80 HTTP`, simply head to the **Export** tab and re-import.
</details>

<details>
<summary><b>Q7: Does uninstalling MistPort delete my deployed Worker?</b></summary>

No. Uninstalling only removes local app settings and cache. Your Cloudflare Worker and any configs already imported into Clash/v2rayNG will keep running until you delete them.
</details>

<details>
<summary><b>Q8: Why do YouTube and X work, while TikTok fails to load?</b></summary>

TikTok enforces strict region and IP controls unrelated to basic node health:
1. **SIM Region Lock (Mobile App)**: Official TikTok apps block Mainland China SIM cards regardless of proxy quality. Test `https://www.tiktok.com` in a mobile browser first to separate SIM lock from IP issues.
2. **Hong Kong Edge Routing & Datacenter IP Risk**: TikTok blocks Hong Kong IPs, and Cloudflare edges closest to Mainland China often egress via HKG. Try switching to a non-HK edge node (e.g., US/JP/SG) via Clash's latency test; for heavy TikTok usage, dedicated non-HK residential IPs are generally required instead of shared Cloudflare datacenter egress.
</details>

---

## Acknowledgements

Built on top of Cloudflare Workers and powered by community edge-routing insights. Proxy client icons belong to their respective authors and are used solely to identify one-tap import targets.

If MistPort helps you, please consider leaving a **Star** — and feel free to open an [Issue](https://github.com/navelcf/MistPort/issues) for bugs or feature requests!
