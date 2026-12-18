<p align="center">
  <img src="assets/hero-banner.png" alt="自建 VPS + 美国静态住宅 IP 极简防泄漏分流方案 v2.0" width="100%" />
</p>

<p align="center">
  <img src="https://img.shields.io/badge/platform-macOS%20%7C%20Windows%20%7C%20Linux-57534e?style=flat-square&labelColor=f4f0e8&color=1d4ed8" alt="Platform" />
  <img src="https://img.shields.io/badge/Clash%20Verge%20Rev-2.5%2B%20%2F%20Mihomo-0f766e?style=flat-square&labelColor=f4f0e8" alt="Clash Verge Rev" />
  <img src="https://img.shields.io/badge/version-v2.0%20Battle--Tested-c25934?style=flat-square&labelColor=f4f0e8" alt="Version" />
  <img src="https://img.shields.io/badge/license-MIT-b45309?style=flat-square&labelColor=f4f0e8" alt="License" />
</p>

<p align="center">
  <a href="#comparison">方案对比</a> ·
  <a href="#architecture">架构图解</a> ·
  <a href="#anti-leak">防泄漏四件套</a> ·
  <a href="#resources">模板与脚本</a> ·
  <a href="#deploy">完整部署</a> ·
  <a href="#verify">一键验收</a> ·
  <a href="#faq">FAQ</a>
</p>

---

## 🎯 你是不是也遇到过这些崩溃瞬间？

- 😤 **买了机场，IP 万人共用**：`claude.ai` 天天弹 Cloudflare 验证甚至封号，海外账号隔三差五让你收短信验证。
- 🤯 **明明买了住宅 IP，怎么还是翻车**：ChatGPT 桌面端照样提示 `Your region is not supported`，Claude / Cursor 动不动转圈超时。
- 🐢 **一开 TUN / 系统代理，国内办公全卡死**：豆包输入法语音转圈、飞书加载慢、公司内网 GitLab / Sonar 进不去。
- 💸 **照抄公开“三件套”，又贵又折腾**：机场 + VPS 白名单跳板 + 住宅代理同时付三份钱，换台电脑还得重新加白名单。

> **这套方案把复杂留给配置模板，把简单留给日常：**
> 用 **1 台自建美国 VPS（VLESS-Reality）** 扛住日常翻墙主线 + **1 颗美国静态住宅 IP（账密鉴权，经 VPS `dialer-proxy` 中转）** 专供 Claude / Cursor，在 **Clash Verge Rev（Mihomo 内核）** 里按域名 + 进程 + DNS 精准分流。经过 **2026-05 → 2026-12 半年重度 AI 开发实战迭代**，模板直接拿走改占位符就能跑。

---

<a id="comparison"></a>

## ⚡ 为什么进化到 v2.0？

<p align="center">
  <img src="assets/comparison-evolution.png" alt="传统公开三件套 vs v1 裸连 vs v2.0 方案演进对比" width="100%" />
</p>

相比 2026 年 5 月仅保 `claude.ai` 网页的初版，**v2.0 做了四次关键升级**：

1. **为什么改用 `dialer-proxy: VPS-Reality` 经 VPS 中转住宅 IP？**
   - 半年实操证明：在国内直接裸连海外 HTTP 住宅代理，晚高峰极易丢包、限速或被干扰。
   - 在 Mihomo 里加一行 `dialer-proxy: VPS-Reality`，即可把 **「本地 ↔ 自建 VPS」跨境链路** 装进你的 VLESS-Reality 加密隧道——**依然不需要机场，依然用账号密码鉴权（不依赖 IP 白名单）**。
   - > [!NOTE]
     > **加密边界说明**：Reality 隧道在自建 VPS 端终止。若住宅服务商仅提供明文 HTTP 代理，则「VPS ↔ 住宅入口」段的代理 Basic 认证头仍为明文（访问 HTTPS 目标站点时的业务内容本身在 `CONNECT` 隧道内仍受端到端 TLS 保护）。**只要住宅商支持 HTTPS 代理，强烈建议开启 `tls: true` 并保持 `skip-cert-verify: false`。**
2. **为什么 ChatGPT / Gemini 不走住宅 IP？**
   - 实测部分高性价比静态住宅段（如 Webshare 部分 IP 池）在 `chatgpt.com` 上反而比干净的自建 VPS 更容易 403，且走 VPS 延迟低 30–50%、不消耗按量计费的住宅流量。

### AI 服务实测分流矩阵

> 下表为**默认推荐选组**。`Proxy` 与 `AI-Residential` 均为手选组（开启 `store-selected: true` 后会记住手动切换），验收时以运行态选中节点为准。

| 服务 / 场景 | 默认策略组（推荐选中） | 核心分流逻辑与实战结论 |
|---|---|---|
| **Claude 全家桶**（网页 / 桌面 / Claude Code / MCP） | `AI-Residential` → `US-Residential-via-VPS` | 覆盖 6 个核心域名 + **全域禁 UDP** + **DoH 走 `#AI-Residential`**；机房 IP 极易触发 Cloudflare 403 |
| **Cursor IDE** | `AI-Residential` → `US-Residential-via-VPS` | 覆盖 5 个核心域名 + **全域禁 UDP** + DoH 走 `#AI-Residential`；进阶模板支持 `7898` 专用入口 |
| **ChatGPT / OpenAI**（网页 / 桌面 / Codex） | `Proxy` → `VPS-Reality` | **拦截 UDP/443 (QUIC)** 堵死 `ab.chatgpt.com` 泄漏；固定 VPS 实测比廉价住宅更稳更快 |
| **Gemini** | `Proxy` → `VPS-Reality` | 显式规则固定到 `Proxy`，避免被误分流 |
| **豆包输入法 / 字节系 / 飞书 / 网易云 / npm / 公司内网** | `DIRECT` | **`sniffer` + 进程名 + 国内/内网 DNS** 三保险，彻底告别开代理后国内软件转圈卡死 |

---

<a id="architecture"></a>

## 🗺️ 核心分流与加密架构

<p align="center">
  <img src="assets/architecture-v2.png" alt="v2.0 核心分流与加密架构图" width="100%" />
</p>

三股流量在本地 **Clash Verge Rev（Mihomo 内核）** 一眼分清，互不干扰：

- 🟠 **高风控 AI（Claude / Cursor）**：禁 UDP → 加密进自建 VPS → `dialer-proxy` 经美国静态住宅 IP 出站，DNS 同步走 `#AI-Residential`，策略组**不放 `DIRECT`**。
- 🔵 **常规海外（ChatGPT / Gemini / GitHub）**：拦截 OpenAI QUIC → 加密进自建 VPS 直接出站，延迟低、不耗住宅流量、IP 永久固定。
- 🟢 **国内与办公内网（豆包 / 飞书 / npm / 内网 GitLab）**：嗅探 + 进程 + `geosite:cn` 命中 `DIRECT`，原速直连不绕路。

---

<a id="anti-leak"></a>

## 🛡️ 防泄漏“四件套”

买了静态住宅 IP 还是触发风控，**90% 不是 IP 不行，而是这 4 个暗坑在后台偷偷泄密**：

<p align="center">
  <img src="assets/anti-leak-shield.png" alt="v2.0 防泄漏四件套：UDP/QUIC 拦截、DNS 地理对齐、sniffer+进程兜底、防静默回退" width="100%" />
</p>

这四项防护已经**全部预置**在仓库的配置模板里；想看 Clash Verge Rev v2.5+ 的全部深度排雷（UI 覆写优先级、DNS 覆写坑、扩展脚本禁区、WebDAV 同步、Unix Socket 审计），直接翻 [docs/clash-verge-pitfalls.md](docs/clash-verge-pitfalls.md)。

---

<a id="resources"></a>

## 🧰 开箱即用资源

按你的需求直接挑选对应文件，不用从零手敲：

| 分类 | 文件 | 适合谁 / 做什么 |
|---|---|---|
| **主力模板** | [templates/clash-verge-minimal.example.yaml](templates/clash-verge-minimal.example.yaml) | 🌟 **新手首选**：VPS-Reality + 住宅 `dialer-proxy` + 防泄漏四件套 + AI/国产分流 |
| **进阶模板** | [templates/clash-verge-advanced.example.yaml](templates/clash-verge-advanced.example.yaml) | 需 Hysteria2/TUIC 备线、专用端口 `7896`/`7898` 与 `sub-rules` 精细放行的重度用户 |
| **扩展脚本** | [templates/global-merge.example.yaml](templates/global-merge.example.yaml) | Clash Verge 全局 Merge：记住手动选组（`store-selected: true`） |
| **扩展脚本** | [templates/global-script-safe-rule.example.js](templates/global-script-safe-rule.example.js) | 全局 Script 安全写法：先判断目标策略组是否存在，切其他订阅不报错 |
| **内网共存** | [templates/profile-script-intranet.example.js](templates/profile-script-intranet.example.js) | 上班族必备：注入公司内网域名直连 + 内网 DNS（未替换占位符自动跳过） |
| **一键验收** | [scripts/verify-proxy.sh](scripts/verify-proxy.sh) | 自动验双出口 IP 分离、Anthropic API JSON `401` 穿透、高频站点与 Unix Socket |
| **专题文档** | [docs/ai-cli-and-ide-proxy.md](docs/ai-cli-and-ide-proxy.md) | Claude Code / Cursor / ChatGPT / Git / Shell / 浏览器防泄漏实操 |
| **专题文档** | [docs/clash-verge-pitfalls.md](docs/clash-verge-pitfalls.md) | Clash Verge Rev 2.5+ 八大高发“配了不生效”排雷手册 |
| **运维合租** | [docs/vps-ops-and-sharing.md](docs/vps-ops-and-sharing.md) | BBR+fq 调优、Hysteria2 备线、手机 FlClash、**2–3 人合租配额重置/只读看板/告警** |

---

<a id="deploy"></a>

## 🛠️ 30 分钟完整部署

> **前置准备**：① 一个可稳定收信的海外邮箱；② 一台 macOS / Windows / Linux 电脑（统一安装 [Clash Verge Rev](https://github.com/clash-verge-rev/clash-verge-rev/releases)）；③ 一个临时可用的代理用于初始购买与安装；④ 支持境外支付的卡/PayPal（买住宅 IP 通常需要，VPS 环节不少商家支持支付宝/微信）。

### 第一步：选一台美国 VPS

系统建议选 **Debian 12** 或 **Ubuntu 22.04 / 24.04 LTS 64-bit**。按预算分两档：

| 档位 | 代表方案 | 线路体验 | 参考价格 | 适合谁 |
|---|---|---|---|---|
| **预算入门档** | 普通美西 KVM（RackNerd / Vultr / DO 等） | 普通线路，晚高峰建议补 Hysteria2 | **~$3–5 / 月** | 单人轻度使用、控成本 |
| **优化主力档** | BandwagonHost（搬瓦工）CN2 GIA-E（2C/1G/1–2 TB） | DC6 / DC9 等 13 机房可迁，晚高峰极稳 | **$169.99 / 年**（2–3 人合租约 $5–7/人/月） | 重度主力、或拉同事朋友合租 |

买完记下邮件里的 **VPS 公网 IP**、**SSH 端口**（搬瓦工默认非 22）和 **root 密码**。

> [!TIP]
> **线路 ≠ IP 信誉**：CN2 GIA-E 决定国内到 VPS 稳不稳，但 Claude / Cloudflare 的拦截看机房 ASN——这正是我们把 VPS 和静态住宅 IP 组合使用的原因。

---

### 第二步：SSH 登录并做好防火墙与网络调优

```bash
ssh root@<YOUR_VPS_IP> -p <SSH_PORT>
```

首次登录后建议先做三件事：
1. 配置 SSH 公钥登录并关闭 root 密码登录（见[安全红线](#security)）；
2. 配置防火墙（如 `ufw`），**只放行 SSH 端口和 `443`**（以及可选的 Hysteria2 UDP 端口），默认拒绝其他入站；
3. 开启 Linux BBR + `fq` 队列调优（参数见 [docs/vps-ops-and-sharing.md](docs/vps-ops-and-sharing.md)）。

---

### 第三步：安装 S-UI 并建 VLESS-Reality 节点

S-UI 让你通过网页界面创建 sing-box 的 VLESS-Reality / TUIC / Hysteria2 入站，免去手写复杂 JSON。

#### 3.1 安全下载并固定版本安装

> [!IMPORTANT]
> 不要直接 `curl | bash` 跑远程可变分支脚本。请先去 [S-UI Releases](https://github.com/alireza0/s-ui/releases) 确认最新稳定标签，下载到私有临时目录审查后再**显式传入版本号**安装：

```bash
set -euo pipefail
SUI_VERSION="<VERSION>" # 替换为 Releases 页确认的稳定标签
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT
curl -fsSL "https://raw.githubusercontent.com/alireza0/s-ui/${SUI_VERSION}/install.sh" -o "${TMP_DIR}/install.sh"
less "${TMP_DIR}/install.sh"
bash "${TMP_DIR}/install.sh" "${SUI_VERSION}"
```

安装结束后立刻保存终端输出的 **面板端口、随机路径、用户名与密码**。

#### 3.2 锁定面板仅监听 `127.0.0.1` + SSH 隧道访问

> [!WARNING]
> **建立 SSH 端口转发不会自动关闭面板的公网监听！** 请确保防火墙**未放行**面板端口，并在首次通过隧道登录 S-UI 后，立刻在设置里将 Web 监听地址改为 `127.0.0.1` 并重启 `s-ui`。

先 `exit` 退出 SSH，在本地终端建立转发隧道（保持该窗口开启）：

```bash
ssh -L 2096:127.0.0.1:<PANEL_PORT> root@<YOUR_VPS_IP> -p <SSH_PORT>
```

浏览器打开 `http://127.0.0.1:2096/<RANDOM_PATH>` 登录并切换简体中文。

#### 3.3 建 VLESS-Reality 主入站与用户

1. **挑 SNI 域名**：用 S-UI 探针挑一个离你 VPS 延迟低、支持 TLS 1.3 + HTTP/2 的大站（如 `www.icloud.com`、`addons.mozilla.org`、`www.microsoft.com`）。
2. **TLS 设置 → 添加 Reality 模板**：类型 `reality`，**SNI** 与**握手服务器**填同一个域名，生成公钥/私钥，启用 uTLS，指纹选 `chrome`。
3. **入站管理 → 添加 VLESS 入站**：端口 `443`，绑定上述 Reality 模板。
4. **用户管理 → 添加用户**：勾选入站，导出链接记录 `UUID`、`public-key`、`short-id`、`SNI`。

> ⚠️ S-UI 导出的地址有时是占位符或内网 IP，写入客户端时必须改成你的 **VPS 公网 IP**。需要加 Hysteria2 / TUIC 抗丢包备线，见 [docs/vps-ops-and-sharing.md](docs/vps-ops-and-sharing.md)。

---

### 第四步：购买美国静态住宅 IP（账号密码鉴权）

选型盯紧三条红线：
- ✅ **Static Residential / ISP Proxy（静态长效）**：固定同一颗美国 ISP IP，切忌买成每次请求轮换的动态住宅或普通机房代理；
- ✅ **账号密码鉴权**：不要选 IP 白名单，彻底免维护；
- ✅ **优先支持 HTTPS 代理**（开启 `tls: true` 且不跳过证书校验），普通 HTTP/SOCKS5 也兼容。

**实测参考**：
- **IPRoyal（Static Residential）**：IP 纯净度较好、账密长效，对 Claude / Cursor 实测表现稳定；
- **Webshare（Static Residential）**：入门便宜（$3–6/月起），但部分 IP 段在 `chatgpt.com` 上容易 403（好在本方案 ChatGPT 默认走 VPS，正好避开短板），Claude 偶尔需后台换 IP；
- 任何同类口碑服务商皆可，本方案零绑定，被风控时换 IP 只改模板 4 行。

#### 安全验真“是否为真住宅”（不落 Shell 历史）

> [!TIP]
> 避免在终端直接敲 `curl -x http://user:pass@host:port`（会把密码留进 Shell 历史与进程列表）。建议接入 Clash Verge 后直接验证，或在受信任环境里用交互隐藏输入：

```bash
# 安全方式：密码不落 Shell 历史、不进命令行参数；保留首尾空格、转义 \ 与 " 并清除 NO_PROXY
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

确认返回的 `country` 为 `US`，且 `org` 为真实 ISP（如 `AT&T`、`Verizon`、`Comcast`、`Spectrum` 等）——**如果显示 `Cogent`、`OVH`、`Hetzner` 等机房名，说明买错套餐了**。

---

### 第五步：导入 Clash Verge Rev 配置

1. 安装 [Clash Verge Rev](https://github.com/clash-verge-rev/clash-verge-rev/releases)（推荐 v2.5+），首次启动授权**服务模式（Service Mode）**。
2. 在 **设置** 中核对 6 项开关：
   - ✅ **服务模式**：已运行
   - ✅ **TUN 模式（虚拟网卡）**：开启
   - ✅ **系统代理**：开启（指向 `127.0.0.1:7897`）
   - ✅ **代理模式**：`Rule`
   - ❌ **DNS 覆写（DNS Settings）**：**务必保持关闭！**（开启会盖掉模板里的 `nameserver-policy`）
   - ❌ **独立 SOCKS 端口**：使用进阶模板的 `7898` 专用入口时保持关闭，防止撞端口
3. 复制 [templates/clash-verge-minimal.example.yaml](templates/clash-verge-minimal.example.yaml)（或进阶模板）到**本仓库目录之外的安全本地路径**（如 `~/clash-local/my-vps-residential.local.yaml`；仓库自带 [.gitignore](.gitignore) 作为第二道防线），替换全部 `<...>` 占位符（注意端口填不带引号的整数）。
4. 在 Clash Verge Rev 选择 **订阅 → 新建 → Type: Local** 导入并启用，再到「代理」页确认：`Proxy` 选 `VPS-Reality`，`AI-Residential` 选 `US-Residential-via-VPS`。
5. （推荐）将 [templates/global-merge.example.yaml](templates/global-merge.example.yaml) 粘贴到「全局扩展配置（Merge）」，防止重启丢选组；配置 Claude Code / Cursor / Git 代理见 [docs/ai-cli-and-ide-proxy.md](docs/ai-cli-and-ide-proxy.md)。

---

### 第六步：一键验收

<a id="verify"></a>

不要凭感觉猜代理有没有生效，直接跑验收脚本（任一必检项异常都会返回**非零退出码**）：

```bash
chmod +x scripts/verify-proxy.sh

# 基础验收（默认混合端口 7897；可选传入 EXPECTED_VPS_IP / EXPECTED_RESIDENTIAL_IP 精确断言）
./scripts/verify-proxy.sh

# 进阶模板用户：同时验证 7896/7898 专用入口，并通过本机 Unix Socket 只读审计运行态
./scripts/verify-proxy.sh --check-listeners --audit-socket
```

脚本会逐项确认 4 件事：
1. **默认出口（`api.ipify.org`）**：合法 IP，应为你的 **VPS 固定 IP**；
2. **Claude 出口（`claude.ai/cdn-cgi/trace`）**：合法 IP，应为你的 **美国静态住宅 IP** 且与 VPS 不同；
3. **Anthropic API 穿透（`api.anthropic.com/v1/models`）**：严格校验返回 `HTTP 401` + `application/json` + `.error.type == "authentication_error"`（证明穿过 Cloudflare 到达 Anthropic 鉴权层）；
4. **高频站点连通性**：`chatgpt.com`、`gemini.google.com`、`cursor.com`、`github.com`、`registry.npmjs.org`。

> 💡 用 `curl` 直接访问 `https://claude.ai/` 首页返回 `403` 通常是 curl 的 TLS 指纹触发反爬挑战，**不代表代理挂了**；请以真实浏览器访问和 `api.anthropic.com` 返回 JSON `401` 为准。

---

<a id="faq"></a>

## ❓ 常见问题

更多深度排雷（UI 覆写优先级、扩展 `Script`/`prepend` 禁区、Unix Socket 审计、WebDAV 同步）见 [docs/clash-verge-pitfalls.md](docs/clash-verge-pitfalls.md)。

<details>
<summary><b>Q: 配置全抄对了，为什么 Claude 的 DNS 还是没走住宅出口，或 TUN 栈与 YAML 不一致？</b></summary>

Clash Verge Rev 的 UI 设置优先级高于 Profile YAML：
1. 确认设置里的**「DNS 覆写」已关闭**，否则整个 `dns:` 块（含 `nameserver-policy`）会被覆盖；
2. 核对运行态不要只看原 Profile，直接看生成的 `clash-verge.yaml` 或运行 `./scripts/verify-proxy.sh --audit-socket`。
</details>

<details>
<summary><b>Q: ChatGPT 桌面端 / 移动端报 "Your region is not supported"，网页却正常？</b></summary>

典型 QUIC (UDP/443) 泄漏。确认在 `chatgpt.com` / `openai.com` 分流规则之前保留了两条 `UDP/443 REJECT` 规则，然后完全退出并重启 ChatGPT 客户端。
</details>

<details>
<summary><b>Q: 豆包输入法语音 / 飞书 / 网易云一开代理就卡死？</b></summary>

部分国产应用硬编码 IP 直连，绕过纯域名规则。确认已开启 `sniffer` 和 `find-process-mode: always`，并保留 `PROCESS-NAME,DoubaoIme,DIRECT`（macOS 可叠加 `PROCESS-PATH-REGEX`）及对应域名直连规则。
</details>

<details>
<summary><b>Q: 规则语法有什么不能踩的坑？</b></summary>

1. **优先 `DOMAIN-SUFFIX`，慎用 `DOMAIN-KEYWORD`**（严禁对 `google` / `api` / `www` 用 KEYWORD）；
2. **`UDP REJECT` 必须在对应 `DOMAIN-SUFFIX` 之前**（首次命中即停）；
3. **`AI-Residential` 策略组不要放 `DIRECT`**，宁可报错也不静默切回国内 IP；
4. **`GEOIP,Private,DIRECT,no-resolve`** 中的 `no-resolve` 只阻止本条规则主动触发 DNS 解析，已知 IP 的私网连接仍会正常命中直连。
</details>

<details>
<summary><b>Q: VPS 晚高峰变慢、突然失联，或者想跟同事朋友合租摊薄成本？</b></summary>

完整排查流程、BBR+`fq` 调优、Hysteria2 抗丢包备线、Cloudflare 应急备线、手机端 FlClash 复用，以及 **2–3 人合租一台 VPS 的配额自动重置 + HAProxy 443 SNI 只读流量看板 + 5 分钟异常告警方案**，全部整理在 [docs/vps-ops-and-sharing.md](docs/vps-ops-and-sharing.md)。
</details>

---

<a id="security"></a>

## 🔐 安全红线

- **VPS 加固**：禁用 SSH 密码登录（仅用 SSH Key），先配防火墙仅放行必要端口，**S-UI 面板绑定 `127.0.0.1` 且永远只通过 SSH 隧道访问**。
- **凭证隔离**：VPS 密码、SSH 私钥、UUID、Reality `public-key` / `short-id`、住宅账密全部存入密码管理器；真实 `.local.yaml` 保存在仓库目录之外（[.gitignore](.gitignore) 仅作为第二道防线），**绝不提交公开仓库**。
- **本地控制面最小暴露**：
  - `allow-lan: false` 仅限制代理端口不向局域网开放；
  - HTTP 外部控制接口由独立的 `external-controller`（及 Clash Verge 外部控制开关）控制，应保持关闭或仅绑定 `127.0.0.1` 并配强 `secret`。核对时直接查系统实际监听套接字（macOS：`lsof -nP -iTCP:9090 -iTCP:9097 -sTCP:LISTEN`；Linux：`ss -lntp`）。
- **隐私体检**：关闭浏览器自带 DoH、限制 WebRTC、核验原生 IPv6；定期运行 `./scripts/verify-proxy.sh` 复核双出口。

---

## 💰 成本估算

| 方案档位 | 组成 | 月均成本 | 年化参考 | 适合人群 |
|---|---|---|---|---|
| **预算入门档** | 普通美西 KVM VPS（~$3–5/月） + 静态住宅 IP（~$3–6/月） | **~$6–11 / 月** | **~$72–132 / 年** | 单人轻度使用，建议搭 Hysteria2 |
| **优化主力档（单人）** | 搬瓦工 CN2 GIA-E（$169.99/年） + 静态住宅 IP（~$4–7/月） | **~$18–21 / 月** | **~$218–254 / 年** | 晚高峰追求极稳的 AI 重度开发者 |
| **优化主力档（2–3 人合租 VPS）** | 搬瓦工 CN2 GIA-E 平摊 + 各自住宅 IP | **~$10–13 / 人 / 月** | **~$120–156 / 人 / 年** | 性价比天花板，配套方案见 [docs/vps-ops-and-sharing.md](docs/vps-ops-and-sharing.md) |

---

## 🙏 致谢与免责声明

本方案最初在两份优秀开源资料基础上整合演进，推荐结合阅读：
- 📺 **VPS + S-UI 搭建**：不良林《【零基础】2026 最新保姆级纯小白节点搭建教程》（[YouTube](https://www.youtube.com/watch?v=MgtOAVOXBWo)）
- 📘 **Clash + 美国住宅 IP 分流思路**：[`caseyjie-create/social-fixed-ip-guide`](https://github.com/caseyjie-create/social-fixed-ip-guide)

核心开源生态：[Clash Verge Rev](https://github.com/clash-verge-rev/clash-verge-rev) · [Mihomo](https://github.com/MetaCubeX/mihomo) · [S-UI](https://github.com/alireza0/s-ui)

> **免责声明**：本仓库内容仅用于个人技术学习、网络架构研究与开发调试记录。使用者应严格遵守所在地区法律法规及各服务商使用条款，因使用本方案产生的任何后果由使用者自行承担。
