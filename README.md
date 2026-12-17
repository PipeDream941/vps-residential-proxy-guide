# 🌐 自建 VPS + 美国静态住宅 IP 代理方案（无机场版 v2.0）

> **AI 时代，你的账号值得一个稳定、干净、无泄漏的身份。**
>
> 通过 **自建美国 VPS（VLESS-Reality，可选 Hysteria2 / TUIC 备线）** 承载日常翻墙主线 + **美国静态住宅 IP（经 VPS `dialer-proxy: VPS-Reality` 中转）** 专供 Claude / Cursor 等严风控 AI 服务，把日常流量与高风控 AI 流量精准分离，既稳又省钱。客户端**统一使用 Clash Verge Rev（Mihomo 内核）**，macOS / Windows / Linux 跨平台通用。

![Platform](https://img.shields.io/badge/platform-macOS%20%7C%20Windows%20%7C%20Linux-lightgrey.svg)
![Clash Verge Rev](https://img.shields.io/badge/Clash%20Verge%20Rev-2.5%2B%20%2F%20Mihomo-green.svg)
![License](https://img.shields.io/badge/license-MIT-blue.svg)

---

## 🚀 v2.0 半年实战升级亮点（2026-05 → 2026-12）

相比最初仅解决 `claude.ai` 网页访问的 v1 版本，v2.0 吸收了半年多在 **Clash Verge Rev 2.5+ / Mihomo** 与 AI 编程重度日常中的真实踩坑与演进：

- 🔐 **VPS 加密前置中转（`dialer-proxy: VPS-Reality`）**：放弃客户端在本地网络直连海外 HTTP 住宅代理，改由自建 VPS 的 VLESS-Reality 加密隧道转发至住宅代理——依然**无机场、无需 IP 白名单**，保护「本地 ↔ VPS」跨境链路免受干扰；若住宅服务商支持 HTTPS 代理，可进一步开启 `tls: true` 保护「VPS ↔ 住宅代理」段的认证凭据。
- 🛡️ **防泄漏“四件套”**：补齐 **QUIC / UDP 拦截**（解决 ChatGPT `ab.chatgpt.com` 区域不支持 & Claude/Cursor HTTP/3 卡顿）、**DNS 出口隔离**（`nameserver-policy` + `#AI-Residential` + `direct-nameserver-follow-policy: true`）、**域名嗅探（`sniffer`）**与**进程规则（`find-process-mode`）**（兜住硬编码 IP 的豆包输入法等国产应用）。
- 🤖 **AI Coding 全家桶覆盖**：Claude 规则补全 6 个域名（新增 `claude.com`、`claudemcpcontent.com`），纳入 **Cursor** 5 域名，整理 **Claude Code / Cursor / ChatGPT / Gemini / Git** 客户端代理实操。
- 🧰 **即拿即用的工程模板与脚本**：拆分独立模板、全局/内网扩展脚本、`.gitignore` 与一键多端口验收脚本，同时沉淀 **Clash Verge Rev v2.5+ 排雷手册**与 **VPS 协议调优 / 2–3 人合租运维架构**。

---

## 📂 仓库结构与快速导航

| 文件 | 说明 |
|---|---|
| [templates/clash-verge-minimal.example.yaml](templates/clash-verge-minimal.example.yaml) | **主力极简模板（推荐新手）**：`VPS-Reality` + 住宅 `dialer-proxy` + 防泄漏四件套 + AI / 国产分流 |
| [templates/clash-verge-advanced.example.yaml](templates/clash-verge-advanced.example.yaml) | **进阶模板**：增加 Hysteria2/TUIC 备线、专用隔离端口 `listeners`（`7896`/`7898`）与 `sub-rules` 放行示例 |
| [templates/global-merge.example.yaml](templates/global-merge.example.yaml) | Clash Verge 全局 Merge 模板（持久化手动选组 `store-selected: true`） |
| [templates/global-script-safe-rule.example.js](templates/global-script-safe-rule.example.js) | 全局扩展 Script 安全写法（先校验目标策略组是否存在，切配置不报错） |
| [templates/profile-script-intranet.example.js](templates/profile-script-intranet.example.js) | 上班族必备：公司内网域名直连 + 内网 DNS 注入脚本模板（未替换占位符自动跳过） |
| [scripts/verify-proxy.sh](scripts/verify-proxy.sh) | 一键验收脚本：严格校验双出口合法 IP、Anthropic API JSON `401` 穿透、高频站点连通性与 Unix Socket 运行态 |
| [docs/ai-cli-and-ide-proxy.md](docs/ai-cli-and-ide-proxy.md) | **专题指南**：Claude Code / Cursor / ChatGPT / Git / Shell / 浏览器防泄漏配置 |
| [docs/clash-verge-pitfalls.md](docs/clash-verge-pitfalls.md) | **排雷手册**：Clash Verge Rev 2.5+ UI 覆写优先级、DNS 覆写坑、UDP 泄漏、扩展禁区、WebDAV 同步、Unix Socket 审计 |
| [docs/vps-ops-and-sharing.md](docs/vps-ops-and-sharing.md) | **运维进阶**：BBR+fq 内核调优、Hysteria2 抗丢包、被墙排查、手机端复用、2–3 人合租配额重置/只读看板/异常告警 |

---

## 💻 客户端选择

**桌面端统一使用 [Clash Verge Rev](https://github.com/clash-verge-rev/clash-verge-rev)（Mihomo 内核，推荐 v2.5+）**。

原因：本方案强依赖 **`dialer-proxy` 链式拨号、`nameserver-policy` 按域分流 DNS、UDP/QUIC 精确拦截、`sniffer` 嗅探与 `listeners` 专用入口**。这些能力在 Clash Verge Rev + Mihomo 下只需一份跨平台 YAML 即可管理（macOS / Windows / Linux 通用），并原生支持 WebDAV 同步与自动备份。手机端（Android）可用基于同内核的 FlClash 复用规则，见 [docs/vps-ops-and-sharing.md](docs/vps-ops-and-sharing.md)。

---

## 📌 本方案与“机场 + VPS + 住宅”三件套的差别

| 维度 | 公开三件套方案 | **本方案 v2.0（无机场版）** |
|---|---|---|
| 翻墙底层 | 买机场订阅（多人共用 IP、频繁轮换） | **自建美国 VPS**（VLESS-Reality 主线，可选 Hysteria2 / TUIC 备线） |
| 住宅 IP 鉴权方式 | 常绑 IP 白名单（强依赖固定跳板机） | **账号密码鉴权**（换设备、换 VPS 均无需维护白名单） |
| 住宅 IP 传输链路 | 本地 → 机场 → VPS → 住宅 → 目标（三跳） | 本地 → **自建 VPS（加密前置）** → 住宅 → 目标（两跳，`dialer-proxy` 一行配置） |
| 住宅 IP 用途 | 全部流量或社媒矩阵统一走住宅 | **精准分流**：仅 Claude / Cursor 走住宅；ChatGPT / Gemini / 日常翻墙走固定 VPS |
| 典型月成本 | 机场 ~$10 + VPS ~$3 + 住宅 ~$4 ≈ **$17+/月** | 预算档 VPS ~$4 + 住宅 ~$4 ≈ **$8/月**；CN2 GIA-E 优化档 ~$14 + 住宅 ~$4 ≈ **$18/月**（支持 2–3 人合租摊薄） |

### 为什么 v2.0 改为 `dialer-proxy: VPS-Reality` 经 VPS 中转住宅 IP？

v1 曾建议客户端在本地直接拨号到 HTTP 住宅代理，但半年实操暴露出两个绕不开的问题：
1. **本地跨境链路脆弱**：普通静态住宅代理的 `http` / `socks5` 入口缺乏抗干扰伪装，从国内直连海外代理端口在晚高峰极易高丢包、限速甚至阻断。
2. **明确加密边界与安全增强**：给住宅节点加上 `dialer-proxy: VPS-Reality` 后，**「本地 ↔ 自建 VPS」这一段跨境链路**会完全封装在你的 VLESS-Reality 加密隧道中，依然不需要机场也不依赖 IP 白名单。需要注意：**Reality 隧道在 VPS 端终止**——如果你的住宅服务商仅提供明文 HTTP 代理（未启用 TLS），则「VPS ↔ 住宅代理入口」之间的 Proxy-Authorization（Basic 认证头）仍是明文传输（访问 HTTPS 目标站点时的业务内容本身仍在 `CONNECT` 隧道内受端到端 TLS 保护）。**因此只要住宅服务商支持 HTTPS 代理，强烈建议在住宅节点上开启 `tls: true` 并保持 `skip-cert-verify: false`**。

### AI 服务实测分流矩阵

> 下表列出的是**默认推荐选组**。因为 `Proxy` 与 `AI-Residential` 均为 `select` 手选组（且开启 `store-selected: true`），你随时可以按需手动切换；验证出口时请以运行态当前选中节点为准。

| 服务 / 场景 | 默认策略组（及推荐选中） | 关键策略与实测经验 |
|---|---|---|
| **Claude（网页 / 桌面 / Claude Code / MCP）** | `AI-Residential` → `US-Residential-via-VPS` | 6 个核心域名全覆盖 + **全域禁 UDP** + **DoH 走 `#AI-Residential`**；机房 VPS IP 极易触发 Cloudflare 403/封控 |
| **Cursor IDE** | `AI-Residential` → `US-Residential-via-VPS` | 5 个核心域名 + **全域禁 UDP** + DoH 走 `#AI-Residential`；可选专用入口 `7898` |
| **ChatGPT / OpenAI（网页 / 桌面 / Codex）** | `Proxy` → `VPS-Reality` | **必须拦截 UDP/443 (QUIC)** 防止 `ab.chatgpt.com` 泄漏国内 IP；实测部分廉价住宅 IP 在 `chatgpt.com` 反而更容易 403，固定 VPS 通常更稳更快 |
| **Gemini** | `Proxy` → `VPS-Reality` | 显式 `DOMAIN,gemini.google.com,Proxy` 避免误分流 |
| **豆包输入法 / 字节系 / 飞书 / 网易云 / npm** | `DIRECT` | 开启 **`sniffer` + `find-process-mode: always`**，用进程名 + 域名双保险减少硬编码 IP 应用绕过域名规则导致的卡死 |

---

## 方案架构

```text
┌──────────────────────────────────────────────────────────────────────┐
│  本地设备 (macOS / Windows / Linux)                                  │
│  Clash Verge Rev 2.5+ (Mihomo 内核 · TUN + 系统代理 · Rule 模式)     │
│  ├── 127.0.0.1:7897  通用混合入口（按主规则表分流）                  │
│  ├── 127.0.0.1:7896  [可选进阶] claude-only 专用隔离入口 (udp:false) │
│  └── 127.0.0.1:7898  [可选进阶] cursor-only 专用隔离入口 (udp:false) │
└───────────────────┬──────────────────────────┬───────────────────────┘
                    │                          │
        ┌───────────┴──────────┐               │  国内 / 局域网 / 字节系 / 公司内网
        │ VLESS-Reality 加密   │               ▼
        │ (TCP 443, 可选 Hy2)  │            DIRECT（直连）
        ▼                      │
┌───────────────────────────┐  │
│  自建美国 VPS (固定 IP)    │  │
│  S-UI / sing-box          │  │
└──────┬───────────────┬────┘  │
       │               │       │
       │ 日常翻墙       │ dialer-proxy 转发
       │ ChatGPT       │ (账号密码鉴权，优先 HTTPS/TLS 代理)
       │ Gemini        ▼
       │     ┌─────────────────────────┐
       │     │ 美国静态住宅 IP (ISP)    │
       │     │ (IPRoyal / Webshare 等)  │
       │     └────────────┬────────────┘
       │                  │ Claude / Cursor
       ▼                  ▼
   目标网站           Claude / Cursor
```

---

## 📖 目录

- [前置准备](#前置准备)
- [完整部署步骤](#完整部署步骤)
  - [第一步：购买并初始化 VPS](#第一步购买并初始化-vps)
  - [第二步：SSH 登录 VPS 并做基础安全与网络调优](#第二步ssh-登录-vps-并做基础安全与网络调优)
  - [第三步：在 VPS 上安装 S-UI 并创建节点](#第三步在-vps-上安装-s-ui-并创建节点)
  - [第四步：购买美国静态住宅 IP（账号密码鉴权）](#第四步购买美国静态住宅-ip账号密码鉴权)
  - [第五步：客户端配置 — Clash Verge Rev](#第五步客户端配置--clash-verge-rev)
  - [第六步：验收与核对](#第六步验收与核对)
- [规则语法与设计要点](#规则语法与设计要点)
- [常见问题](#常见问题)
- [安全建议](#安全建议)
- [成本估算](#成本估算)
- [致谢与免责声明](#致谢与免责声明)

---

## 前置准备

- ✅ 一个海外能稳定收信的邮箱（VPS 与住宅 IP 注册及工单验证）
- ✅ 一台 macOS / Windows / Linux 电脑
- ✅ **一个临时可用的代理通道**，用于在初始阶段购买 VPS、安装 S-UI 和验证住宅 IP
- ⚠️ **一张支持境外支付的卡（Visa / MasterCard / PayPal）**：购买美国静态住宅 IP 时通常需要；VPS 环节不少商家（含搬瓦工）支持支付宝/微信

---

## 完整部署步骤

### 第一步：购买并初始化 VPS

系统建议选择 **Debian 12** 或 **Ubuntu 22.04 / 24.04 LTS 64-bit**。

按预算和网络体验分两档：

| 档位 | 代表方案 | 线路特点 | 参考价格 | 适合人群 |
|---|---|---|---|---|
| **性价比入门档** | 普通美西 KVM VPS（RackNerd / Vultr / DigitalOcean 等） | 普通线路，晚高峰可能波动（建议配合 Hysteria2 抗丢包） | ~$3–6 / 月 | 单人轻度使用、控预算 |
| **优化线路主力档** | BandwagonHost（搬瓦工）CN2 GIA-E（2 核 / 1GB / 1–2 TB 月流量 / 2.5Gbps） | DC6 CN2 GIA-E / DC9 CN2 GIA 等 13 机房可迁，晚高峰极稳 | $169.99 / 年（约 $14.2/月；2–3 人合租约 $5–7/人/月） | 重度主力、或 2–3 位朋友合租 |

购买后从邮件或面板记录：**VPS 公网 IP**、**SSH 端口**（搬瓦工默认非 22 端口）和 **root 密码**。

> 💡 **线路 ≠ IP 信誉**：CN2 GIA-E 解决的是“国内到 VPS 快且稳”，但 Claude / Cloudflare 的拦截看的是机房 ASN，这正是我们叠加静态住宅 IP 的原因。

---

### 第二步：SSH 登录 VPS 并做基础安全与网络调优

```bash
ssh root@<YOUR_VPS_IP> -p <SSH_PORT>
```

首次登录后建议立刻完成三件事：
1. **配置 SSH 公钥登录并禁用密码登录**（见下方[安全建议](#安全建议)）；
2. **先配置防火墙（如 `ufw`）**：仅放行你的 SSH 端口和后续需要的 `443`（以及可选的 Hysteria2 UDP 端口），默认拒绝其他入站；
3. **开启 BBR + `fq` 队列调优**（详细参数与 Hysteria2 备线见 [docs/vps-ops-and-sharing.md](docs/vps-ops-and-sharing.md)）。

---

### 第三步：在 VPS 上安装 S-UI 并创建节点

S-UI 让你通过网页图形界面管理 sing-box 的 VLESS-Reality / TUIC / Hysteria2 入站，避免手写复杂 JSON。

#### 3.1 安全获取并安装 S-UI

不建议盲目直接 `curl | bash` 执行远程可变分支脚本。请前往 [S-UI Releases](https://github.com/alireza0/s-ui/releases) 查看最新稳定版本与校验信息，**先下载脚本审查并固定版本号**后再执行：

```bash
# 示例：使用独立私有临时目录下载指定稳定版本脚本，先审查再显式传入版本号安装
# 请先前往 https://github.com/alireza0/s-ui/releases 确认最新稳定标签（如 v1.3.x）
set -euo pipefail
SUI_VERSION="<VERSION>"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT
curl -fsSL "https://raw.githubusercontent.com/alireza0/s-ui/${SUI_VERSION}/install.sh" -o "${TMP_DIR}/install.sh"
less "${TMP_DIR}/install.sh"
# 确认脚本内容无误且与对应 Release 资产校验一致后再执行（显式传入版本号）
bash "${TMP_DIR}/install.sh" "${SUI_VERSION}"
```

安装完成后**立刻复制保存终端输出的面板端口、随机路径、用户名与密码**。

#### 3.2 锁定面板仅监听本机回环 + 防火墙限制

⚠️ **重要安全提醒**：建立 SSH 端口转发**不会自动关闭面板的公网监听**！安装完成后请先确认两件事：
1. 防火墙**绝对不要放行** S-UI 面板端口（仅放行 SSH 和代理端口）；
2. 在 S-UI 面板设置中将 Web 监听地址限定为 `127.0.0.1`（如初始监听 `0.0.0.0`，通过 SSH 隧道登录后第一时间改回 `127.0.0.1` 并重启 `s-ui`）。

#### 3.3 挑选低延迟 Reality SNI 域名

使用 S-UI 自带探针或本机实测，挑一个支持 TLS 1.3 + HTTP/2 且离你的 VPS 延迟低的大型站点（如 `www.icloud.com`、`addons.mozilla.org`、`www.microsoft.com` 等）作为 **SNI / 握手服务器**。

#### 3.4 通过 SSH 本地端口转发访问 S-UI 后台

先 `exit` 退出 SSH，再在本地终端建立隧道：

```bash
ssh -L 2096:127.0.0.1:<PANEL_PORT> root@<YOUR_VPS_IP> -p <SSH_PORT>
```

保持该终端窗口开启，浏览器打开 `http://127.0.0.1:2096/<RANDOM_PATH>` 登录并切换简体中文。

#### 3.5 创建 VLESS-Reality 主入站（必选）

1. **TLS 设置 → 添加 Reality 模板**：类型 `reality`，填写选定的 **SNI** 和相同的**握手服务器**，点击生成公钥/私钥，启用 uTLS，指纹选 `chrome`。
2. **入站管理 → 添加 VLESS 入站**：类型 `vless`，端口 `443`，选择刚建的 Reality 模板。
3. **可选备线**：如需要 UDP 抗丢包备线，可部署 Hysteria2 或 TUIC，并尽量配置正规证书避免跳过证书校验（详见 [docs/vps-ops-and-sharing.md](docs/vps-ops-and-sharing.md)）。
4. **用户管理 → 添加用户**：勾选对应入站，导出链接/参数（记录 `UUID`、`public-key`、`short-id`、`SNI`）。

> ⚠️ **常见坑**：S-UI 导出的节点链接里地址字段有时是占位符或内网 IP，写入客户端配置时必须改成你的 **VPS 公网 IP**。

---

### 第四步：购买美国静态住宅 IP（账号密码鉴权）

#### 4.1 选型要点（半年实操心得）

核心门槛：
- ✅ **静态住宅（Static Residential / ISP Proxy）**：长期固定同一个美国 ISP IP，切忌买成每次请求轮换的动态住宅或普通机房代理；
- ✅ **账号密码鉴权**：不要选 IP 白名单，否则换设备/换 VPS 维护成本极高；
- ✅ **支持 HTTPS 或 HTTP/SOCKS5 协议**：**若服务商支持 HTTPS 代理（TLS 加密代理连接），优先开启 `tls: true` 且不跳过证书校验**，可进一步保护「VPS ↔ 住宅代理」段的认证凭据。

常见服务商实测对比：
- **IPRoyal（Static Residential）**：IP 纯净度较好、稳定，支持长期固定账密 HTTP/SOCKS5，实操中对 Claude / Cursor 表现稳定；
- **Webshare（Static Residential）**：入门便宜（$3–6/月起），但部分 IP 段在 `chatgpt.com` 上会被 403，且在 `claude.ai` 上偶尔需要后台替换 IP；适合预算敏感用户（本方案本就让 ChatGPT 默认走 VPS，刚好避开它在 ChatGPT 上的短板）；
- **其他口碑静态 ISP 服务商**：本方案无强绑定，某颗 IP 被风控时直接换 IP 或换服务商，客户端只需更新 `US-Residential-via-VPS` 的连接参数即可。

#### 4.2 安全验证“是否为真住宅”（不要把账密写进命令行历史）

⚠️ 避免在终端直接敲 `curl -x http://user:pass@host:port ...`——这会把明文账密写进 Shell 历史记录和进程参数（`ps` 可见），且如果在国内直连验证还会明文经过本地网络。

推荐用**已接入 VPS 后**通过 Clash Verge Rev 的 `AI-Residential` 出口直接测试；若确实需要单独验证住宅代理本身，请在 VPS 上（或受信任环境中）用交互式隐藏输入 + `curl -K` 临时配置执行：

```bash
# 安全方式：密码不落 Shell 历史，不出现在命令行参数中；保留密码首尾空格、转义 \ 与 " 并清除 NO_PROXY
IFS= read -r -p "住宅代理地址 (host:port): " RES_ADDR
IFS= read -r -p "用户名: " RES_USER
IFS= read -r -s -p "密码: " RES_PASS; echo
ESC_ADDR="${RES_ADDR//\\/\\\\}"; ESC_ADDR="${ESC_ADDR//\"/\\\"}"
ESC_CRED="${RES_USER}:${RES_PASS}"
ESC_CRED="${ESC_CRED//\\/\\\\}"; ESC_CRED="${ESC_CRED//\"/\\\"}"
curl -q -fsS --max-time 12 --noproxy '' -K - https://ipinfo.io/json <<EOF
proxy = "http://${ESC_ADDR}"
proxy-user = "${ESC_CRED}"
EOF
unset RES_ADDR RES_USER RES_PASS ESC_ADDR ESC_CRED
```

> 若住宅商支持 HTTPS 代理，把上面 `http://` 改为 `https://`。

核对返回 JSON：
- `country` 应为 `US`；
- `org` 应为真实住宅/ISP 运营商（如 `AT&T`、`Verizon`、`Comcast`、`Spectrum`、`Cox`、`RCN` 等），**如果显示 `Cogent`、`OVH`、`Hetzner`、`DigitalOcean` 等数据中心名，说明买错套餐了**。

---

### 第五步：客户端配置 — Clash Verge Rev

#### 5.1 安装与基础设置

从 [Clash Verge Rev Releases](https://github.com/clash-verge-rev/clash-verge-rev/releases) 安装对应平台包，首次启动授权**服务模式（Service Mode）**。

在 **设置** 中核对以下 6 项（极其关键，细节见 [docs/clash-verge-pitfalls.md](docs/clash-verge-pitfalls.md)）：

- ✅ **服务模式**：已安装并运行（TUN 依赖此服务）
- ✅ **TUN 模式（虚拟网卡）**：开启
- ✅ **系统代理**：开启（默认指向 `127.0.0.1:7897`）
- ✅ **代理模式**：`Rule`（规则模式）
- ❌ **DNS 覆写（DNS Settings）**：**保持关闭！**（开启会覆盖掉配置里的 `nameserver-policy`，导致 Claude/Cursor 的 DNS 分流失效）
- ❌ **独立 SOCKS 端口**：如打算使用进阶模板的 `7898`（`cursor-only`），保持独立 SOCKS 端口关闭避免撞端口

#### 5.2 导入配置模板

1. 复制 [templates/clash-verge-minimal.example.yaml](templates/clash-verge-minimal.example.yaml)（新手推荐）或 [templates/clash-verge-advanced.example.yaml](templates/clash-verge-advanced.example.yaml)（含专用隔离入口与备线）到**本仓库目录之外的安全本地路径**（如 `~/clash-local/my-vps-residential.local.yaml`；仓库自带的 [.gitignore](.gitignore) 也已忽略 `*.local.yaml`，但仍强烈建议将真实配置存放在仓库外）。
2. 替换其中全部 `<...>` 占位符（注意端口号必须是不带引号的整数，如 `port: 8080`）。
3. 在 Clash Verge Rev 中选择 **订阅 → 新建 → Type: Local** 导入该文件并点击启用。
4. （推荐）将 [templates/global-merge.example.yaml](templates/global-merge.example.yaml) 粘贴到「全局扩展配置（Merge）」，确保重启不丢选组；如有公司内网域名，再按需将 [templates/profile-script-intranet.example.js](templates/profile-script-intranet.example.js) 贴入对应配置的「编辑脚本」并替换占位符。
5. 到「代理」页确认默认选组：`Proxy` 选中 `VPS-Reality`（或 `VPS-Fallback`），`AI-Residential` 选中 `US-Residential-via-VPS`。

#### 5.3 配置 Claude Code / Cursor / Git

详见专题指南：[docs/ai-cli-and-ide-proxy.md](docs/ai-cli-and-ide-proxy.md)。

---

### 第六步：验收与核对

#### 方式 1：一键运行验收脚本（推荐）

```bash
chmod +x scripts/verify-proxy.sh

# 基础验收（默认混合端口 7897；可选传入 EXPECTED_VPS_IP / EXPECTED_RESIDENTIAL_IP 做精确断言）
./scripts/verify-proxy.sh

# 若使用了进阶模板的 7896/7898 专用口，且想通过本机 Unix Socket 核对内核运行态
./scripts/verify-proxy.sh --check-listeners --audit-socket
```

脚本会严格验证 4 件事（任意必检项失败都会返回**非零退出码**）：
1. **默认出口（`api.ipify.org`）**：校验返回值为合法 IP，应为你的 **VPS 固定 IP**；
2. **Claude 分流出口（`claude.ai/cdn-cgi/trace`）**：校验返回值为合法 IP，应为你的 **美国静态住宅 IP**，且与 VPS IP 不同；
3. **Anthropic API 穿透（`api.anthropic.com/v1/models`）**：校验返回 **`HTTP 401`** + `Content-Type: application/json` + `authentication_error`（证明已穿过 Cloudflare 到达 Anthropic 鉴权层）；
4. **高频站点连通性**：`chatgpt.com`、`gemini.google.com`、`cursor.com`、`github.com`、`registry.npmjs.org`。

> 💡 **避坑提示**：用 `curl` 直接访问 `https://claude.ai/` 首页返回 `403` 通常是 `curl` 的 TLS 指纹触发 Cloudflare 挑战，**不代表代理失效**；请以真实浏览器访问结果与 `api.anthropic.com` 返回 JSON `401` 为准。

#### 方式 2：在 Clash Verge「连接」页肉眼核对

打开浏览器无痕窗口依次访问目标站点，在 Clash Verge **连接**页确认链路（默认选组状态下）：

| 访问目标 | 命中规则 | 默认预期出站链路 |
|---|---|---|
| `claude.ai:443` / `api.anthropic.com:443` | `DOMAIN-SUFFIX` | `AI-Residential` → `US-Residential-via-VPS`（经 `VPS-Reality`） |
| `cursor.com:443` | `DOMAIN-SUFFIX` | `AI-Residential` → `US-Residential-via-VPS` |
| `chatgpt.com:443` / `gemini.google.com:443` | `DOMAIN-SUFFIX` / `DOMAIN` | `Proxy` → `VPS-Reality` |
| 豆包 / 飞书 / 网易云 / 国内站点 | `PROCESS-NAME` / `DOMAIN-SUFFIX` / `GEOSITE,CN` | `DIRECT` |

---

## 规则语法与设计要点

1. **优先用 `DOMAIN-SUFFIX`，慎用 `DOMAIN-KEYWORD`**：`DOMAIN-SUFFIX,claude.ai` 精确匹配根域与子域且不误伤 `notclaude.ai`；严禁对 `google` / `api` / `www` 使用 `DOMAIN-KEYWORD`。
2. **`UDP REJECT` 必须写在对应 `DOMAIN-SUFFIX` 之前**：Mihomo 规则自上而下首次命中即停止，若顺序写反，UDP 拦截不会生效。
3. **`AI-Residential` 策略组不要放 `DIRECT`**：宁可暂时报错，也不要静默切回国内 IP 导致账号风控。
4. **理解 `GEOIP,Private,DIRECT,no-resolve` 的真实含义**：`no-resolve` 只阻止本条规则**主动触发 DNS 解析**，避免对域名连接产生不必要的查询；对于直连 IP 或此前已解析出目标 IP 的连接，若属于私网段仍会正常命中直连。

---

## 常见问题

更多 Clash Verge Rev 深度排雷（UI 覆写优先级、扩展 `Script`/`prepend` 禁区、Unix Socket 审计、WebDAV 同步）见 [docs/clash-verge-pitfalls.md](docs/clash-verge-pitfalls.md)。

<details>
<summary><b>Q: 配置都照抄了，为什么 Claude 的 DNS 还是没走住宅出口，或 TUN 栈/IPv6 和 YAML 不一致？</b></summary>

Clash Verge Rev 的 UI 设置优先级高于 Profile YAML。请重点检查：
1. 设置中**「DNS 覆写」必须关闭**，否则整个 `dns:` 块（含 `nameserver-policy`）会被覆盖；
2. 核对运行态不要只看原 Profile，直接看生成的 `clash-verge.yaml` 或运行 `./scripts/verify-proxy.sh --audit-socket`。
</details>

<details>
<summary><b>Q: ChatGPT 桌面端 / 移动端报 "Your region is not supported"，但网页正常？</b></summary>

典型 QUIC (UDP/443) 泄漏。确认配置中在 `chatgpt.com` / `openai.com` 分流规则之前保留了：
```yaml
- AND,((NETWORK,UDP),(DST-PORT,443),(DOMAIN-SUFFIX,chatgpt.com)),REJECT
- AND,((NETWORK,UDP),(DST-PORT,443),(DOMAIN-SUFFIX,openai.com)),REJECT
```
然后重启 ChatGPT 客户端。
</details>

<details>
<summary><b>Q: 豆包输入法语音 / 飞书 / 网易云开了代理后卡住？</b></summary>

部分国产应用会硬编码 IP 直连，绕过纯域名规则。请确认已启用 `sniffer` 和 `find-process-mode: always`，并在规则中保留 `PROCESS-NAME,DoubaoIme,DIRECT`（macOS 可叠加 `PROCESS-PATH-REGEX`）及对应域名直连规则。
</details>

<details>
<summary><b>Q: claude.ai 还是提示 Cloudflare challenge / unable to connect？</b></summary>

1. 跑 `./scripts/verify-proxy.sh`，确认 Claude 出口 IP 与 VPS IP 不同，且 `api.anthropic.com` 返回 JSON `401`；
2. 按 §4.2 的安全方式检查住宅 IP 的 `ipinfo.io/json`，确认 `org` 为真实 ISP 而非数据中心；
3. 检查浏览器自带 DoH、WebRTC 和原生 IPv6 是否泄漏；
4. 若单颗住宅 IP 已被拉黑，在住宅服务商后台更换新 IP，仅更新本地 YAML 里 `US-Residential-via-VPS` 的 `server` / `port` 即可。
</details>

<details>
<summary><b>Q: VPS 晚高峰变慢或突然完全连不上？</b></summary>

1. 在 VPS 上先开启 BBR + `fq` 内核调优，并补充 **Hysteria2 (UDP/QUIC)** 备线；
2. 如果新开 TCP 和 UDP 端口从国内全部超时但海外可连，排查服务商网络故障后考虑 IPv4 被封；
3. 具体排查顺序、Cloudflare 应急备线及机房迁移指南见 [docs/vps-ops-and-sharing.md](docs/vps-ops-and-sharing.md)。
</details>

---

## 安全建议

- **VPS 加固**：禁用 SSH 密码登录（仅用 SSH Key），先配防火墙只放行必要端口（SSH + `443` / 备线端口），**S-UI 面板绑定 `127.0.0.1` 且永远只通过 SSH 隧道访问**。
- **凭证隔离**：VPS 密码、SSH 私钥、UUID、Reality `public-key` / `short-id`、住宅账密全部存入密码管理器；真实 `.local.yaml` 保存在仓库目录之外（仓库内 [.gitignore](.gitignore) 仅作为第二道保险），**绝不提交到任何公开仓库或贴入公开聊天室**。
- **本地控制面最小暴露**：
  - `allow-lan: false` 控制代理端口不向局域网开放；
  - HTTP 控制接口由独立的 `external-controller`（以及 Clash Verge 设置中的外部控制开关）控制，应保持关闭或仅绑定 `127.0.0.1` 并配强 `secret`。核对时不要只看 `/configs` API，建议直接查系统实际监听套接字（macOS：`lsof -nP -iTCP:9090 -iTCP:9097 -sTCP:LISTEN`；Linux：`ss -lntp`）。
- **隐私防护**：在浏览器关闭自带 DoH、限制 WebRTC 泄漏、核验原生 IPv6；定期运行 `./scripts/verify-proxy.sh` 复核双出口 IP。

---

## 成本估算

| 方案档位 | 组成 | 月均成本 | 年化参考 | 备注 |
|---|---|---|---|---|
| **预算入门档** | 普通美西 KVM VPS（~$3–5/月） + 静态住宅 IP（~$3–6/月） | **~$6–11 / 月** | **~$72–132 / 年** | 适合单人轻度使用，建议搭 Hysteria2 |
| **优化线路主力档** | 搬瓦工 CN2 GIA-E（$169.99/年） + 静态住宅 IP（~$4–7/月） | **~$18–21 / 月** | **~$218–254 / 年** | 晚高峰极稳；**2–3 人合租 VPS 后单人总成本可降到 ~$10–13/月** |

> 需要和朋友/同事合租一台高配 VPS、按月自动重置每人配额并搭建只读流量看板与告警？参考 [docs/vps-ops-and-sharing.md](docs/vps-ops-and-sharing.md)。

---

## 🙏 致谢与免责声明

### 致谢

本方案最初在两份优秀开源资料基础上整合演进，推荐结合阅读：
- 📺 **VPS + S-UI 搭建**：不良林《【零基础】2026 最新保姆级纯小白节点搭建教程》（[YouTube](https://www.youtube.com/watch?v=MgtOAVOXBWo)）
- 📘 **Clash + 美国住宅 IP 分流思路**：[`caseyjie-create/social-fixed-ip-guide`](https://github.com/caseyjie-create/social-fixed-ip-guide)

核心开源生态：
- [Clash Verge Rev](https://github.com/clash-verge-rev/clash-verge-rev) — 跨平台代理客户端
- [Mihomo](https://github.com/MetaCubeX/mihomo) — Clash Meta 代理内核
- [S-UI](https://github.com/alireza0/s-ui) — VPS 端节点管理面板

### 免责声明

本仓库内容仅用于个人技术学习、网络架构研究与开发调试记录。使用者应严格遵守所在地区法律法规及各服务商使用条款，因使用本方案产生的任何后果由使用者自行承担。
