# 🌐 自建 VPS + 美国住宅 IP 方案（无机场版）

> **AI 时代，你的账号值得一个稳定的身份。**
>
> 通过 **自建美国 VPS（VLESS-Reality / TUIC）** 做日常翻墙主线 + **美国静态住宅 IP** 专门给 Claude 出口，把日常上网与"需要干净住宅 IP 的网站"分开走，既稳又省钱。客户端**统一使用 Clash Verge Rev**（macOS / Windows / Linux 三端通用），一次配好长期使用。

![Platform](https://img.shields.io/badge/platform-macOS%20%7C%20Windows%20%7C%20Linux-lightgrey.svg)
![Clash](https://img.shields.io/badge/Clash%20Verge%20Rev-supported-green.svg)

---

## 💻 客户端选择

**所有平台统一使用 [Clash Verge Rev](https://github.com/clash-verge-rev/clash-verge-rev)**。

原因：本方案需要按域名做分流（Claude → 住宅 IP / 其余 → VPS），这种规则化分流在 Clash Verge Rev 里只需写一份 YAML 就能跨平台使用。v2rayN 虽然也能装 VLESS-Reality / TUIC 节点，但**配置住宅代理 + 规则分流的体验远不如 Clash Verge Rev**，所以本方案放弃 v2rayN，**Windows 也用 Clash Verge Rev**。

---

## 📌 本方案与"机场 + VPS + 住宅"三件套的差别

很多公开教程会让你买 **机场订阅 + VPS + 住宅 IP** 三样东西。本方案做了两点不一样的选择：

| 维度 | 公开三件套方案 | **本方案** |
|------|---------------|---------------------|
| 翻墙底层 | 买机场订阅 | **自建美国 VPS**（VLESS-Reality + TUIC） |
| 住宅 IP 用途 | 给所有社媒 / AI 服务做固定出口 | **只给 `claude.ai` 用**，因为 Cloudflare 会拦机房 IP |
| 住宅 IP 鉴权方式 | IP 白名单，所以需要 VPS 做"固定跳板" | **账号密码鉴权**，所以**不需要** VPS 做前置跳板 |
| 链路层级 | 本地 → 机场 → VPS → 住宅 → 目标 | 本地 → 客户端 → **VPS（主）** 或 **住宅（仅 claude.ai）** → 目标 |
| 月成本 | 机场 ~$10 + VPS ~$1 + 住宅 ~$4 ≈ $15/月 | VPS ~$3-6 + 住宅 ~$3-6 ≈ **$6-12/月** |

### 为什么不买机场？

- 机场节点 IP 会被大量用户共用、定期轮换，**对 Claude / OpenAI / 社媒账号都是减分项**
- 自建 VPS 的核心价值是 **IP 固定、链路可控、配置自己掌握**；如果选择 CN2 GIA-E 这类优化线路，成本会高一些，但稳定性和晚高峰体验更好
- VPS 的 IP 永久固定，**不会因机场节点变更影响登录态**

### 为什么住宅 IP 只给 Claude 用？

经过对比测试：

- **`claude.ai`（网页 / 桌面客户端）**：Cloudflare 会对机房 IP 发起 challenge，VPS 直连经常被拦 → **必须走住宅 IP**
- **`api.anthropic.com`、ChatGPT、Gemini、其他社媒**：通过 VPS 直接访问完全没问题，且 **VPS 延迟比绕一圈住宅 IP 低 30-50%**
- → 所以**只把 `claude.ai` 系列域名指向住宅 IP**，其余统统走 VPS，性价比最高

### 为什么我们的住宅 IP 不需要 VPS 做跳板？

公开方案里 VPS 是"住宅代理白名单里的那个固定 IP"，否则机场 IP 每次变了都得重新加白名单。**本方案选用账号密码鉴权的住宅 IP**（Webshare 等），客户端直接拨号到住宅代理服务器，**不依赖白名单**，所以也不需要 VPS 做前置跳板。

---

## 😱 这套方案能解决哪些问题？

- 🤖 **Claude 网页 / 桌面版疯狂出现 "Cloudflare challenge" / "unable to connect"** → 走住宅 IP 解决
- 🚫 **机场节点 IP 一变，账号就要短信验证、邮箱验证** → 自建 VPS 永久固定，告别这类风控
- 🐢 **机场晚高峰卡到怀疑人生** → 自建 VPS 不与他人共用带宽
- 🔐 **不想把代理密码暴露在第三方机场后台** → 自建 VPS，密码自己掌握

---

## 💡 我们用了什么

### 1️⃣ 美国 VPS（翻墙主力 + Claude 以外所有流量出口）

- **服务商**：BandwagonHost（搬瓦工，老牌可信，KiwiVM 面板对新手友好）
- **方案**：CN2 GIA-E（视频同款）
- **配置**：2 核 / 1GB 内存 / 20GB 硬盘 / 1000GB 月流量 / 2.5Gbps 带宽
- **可选机房**：DC6 CN2 GIA-E、DC9 CN2 GIA、日本软银、美国、加拿大、荷兰等 13 个机房
- **价格**：$169.99 / 年
- **面板**：S-UI（用于在 VPS 上图形化创建 VLESS-Reality / TUIC 节点）

> 任意支持 root 权限、能装 S-UI 的美国 VPS 都行（Racknerd / Vultr / DigitalOcean / Linode 等），搬瓦工 CN2 GIA-E 只是按视频教程选择的示例方案。

### 2️⃣ 美国静态住宅 IP（只用于 `claude.ai`）

- **服务商**：Webshare（静态住宅 / Static Residential 套餐）
- **鉴权方式**：**账号密码**（关键，不要选 IP 白名单）
- **价格**：$3-6 / 月起
- **协议**：HTTP 代理（在 Clash 里 `type: http`）

> 任何提供「静态住宅 + 账号密码鉴权 + HTTP/SOCKS5」的服务商都可以。本方案对住宅 IP 服务商**没有强绑定**，被风控时换一家即可。

---

## 📖 目录

- [方案架构](#方案架构)
- [前置准备](#前置准备)
- [完整部署步骤](#完整部署步骤)
  - [第一步：购买并初始化 VPS](#第一步购买并初始化-vps)
  - [第二步：SSH 登录 VPS](#第二步ssh-登录-vps)
  - [第三步：在 VPS 上安装 S-UI 并建节点](#第三步在-vps-上安装-s-ui-并建节点)
  - [第四步：购买美国住宅 IP（账号密码鉴权）](#第四步购买美国住宅-ip账号密码鉴权)
  - [第五步：客户端配置 — Clash Verge Rev](#第五步客户端配置--clash-verge-rev)
  - [第六步：验证](#第六步验证)
- [Clash 完整配置示例](#clash-完整配置示例)
- [规则语法说明](#规则语法说明)
- [常见问题](#常见问题)
- [安全建议](#安全建议)
- [成本估算](#成本估算)

---

## 方案架构

```
┌───────────────────────────────────────────┐
│   本地设备 (Mac / Windows / Linux)         │
│   Clash Verge Rev (TUN 模式)               │
└──────────────────┬────────────────────────┘
                   │
       ┌───────────┴────────────┐
       │                        │
       ↓                        ↓
┌────────────────┐    ┌──────────────────────┐
│ claude.ai 系列  │    │ 其他翻墙流量          │
│ → 住宅 IP       │    │ → 自建美国 VPS        │
│ (Webshare)      │    │ (VLESS-Reality/TUIC) │
│ HTTP 代理       │    │ 端口 443             │
└────────┬───────┘    └──────────┬───────────┘
         │                       │
         ↓                       ↓
┌────────────────┐    ┌──────────────────────┐
│ 美国住宅 ISP    │    │ 美国 VPS (固定 IP)    │
│ (Verizon/AT&T   │    │ S-UI 管理节点         │
│  /Comcast 等)   │    │                      │
└────────┬───────┘    └──────────┬───────────┘
         │                       │
         └───────────┬───────────┘
                     ↓
            ┌────────────────┐
            │   目标网站      │
            │ (Claude/GPT/   │
            │  社媒/...)      │
            └────────────────┘
```

### 各层职责

| 层级 | 作用 | 是否可替换 |
|------|------|-----------|
| **VPS（VLESS-Reality）** | 翻墙主线，承载除 `claude.ai` 外所有代理流量 | IP 永久固定，是核心；换 VPS 需要同步更新客户端 |
| **VPS（TUIC）** | VLESS-Reality 不通时的备用通道（同一台 VPS，同端口） | 同上 |
| **住宅 IP** | 专供 `claude.ai`、`anthropic.com` 等被 Cloudflare 拦截的域名 | 可换服务商，只需更新两行配置 |
| **客户端规则** | 在本地决定哪个域名走 VPS、哪个走住宅 | 唯一需要维护的规则文件 |

---

## 前置准备

### 你需要准备

- ✅ 一个海外能收信的邮箱（VPS 服务商和住宅 IP 服务商都要邮箱验证）
- ✅ 一台 macOS / Windows / Linux 电脑
- ✅ **当前已经有一个能用的代理通道**用来购买 VPS / 安装 S-UI / 测试连接（任何一个能翻墙的代理都行；如果没有，可以借朋友的临时用一下）
- ⚠️ **一张能在境外网站消费的卡（PayPal / Visa / MasterCard）—— 仅当你打算购买 Webshare 等美国静态住宅 IP 时才需要**。如果你只想自建 VPS、不需要住宅 IP（比如不强求 `claude.ai` 网页版稳定），那 VPS 这一环很多商家（含搬瓦工）都支持支付宝 / 微信，完全可以不用境外卡。

### 客户端

**统一使用** [Clash Verge Rev](https://github.com/clash-verge-rev/clash-verge-rev)（Mihomo 内核，支持 TUN 模式 + 规则分流，macOS / Windows / Linux 都有原生安装包）。

---

## 完整部署步骤

### 第一步：购买并初始化 VPS

#### 推荐配置

如果想和视频教程保持一致，可以直接选搬瓦工 CN2 GIA-E 方案：

| 方案 | CPU | 内存 | 硬盘 | 月流量 | 带宽 | 可选地区（机房） | 价格 | 购买链接 |
|------|-----|------|------|--------|------|------------------|------|----------|
| CN2 GIA-E（视频同款） | 2 核 | 1GB | 20GB | 1000GB | 2.5Gbps | DC6 CN2 GIA-E、DC9 CN2 GIA、日本软银、美国、加拿大、荷兰等 13 个机房 | $169.99 / 年 | [BandwagonHost 官网](https://bandwagonhost.com) |

系统建议选择 **Debian 12** 或 **Ubuntu 22.04 LTS 64-bit**（后续教程基于此）。

#### 购买流程（以搬瓦工为例，其他服务商通用）

1. 进入产品页 → 选择 **CN2 GIA-E** 方案 → 选择机房（优先 DC6 CN2 GIA-E 或 DC9 CN2 GIA）
2. 复制优惠码（论坛 / 官方推特常年有） → 结算
3. **注册邮箱必须真实**（账户验证 + 后续工单全靠它），其他字段（地址、电话）可随意
4. 用 PayPal 或信用卡付款
5. 等 1-30 分钟收到 **OS install completed** 邮件，记下：
   - **VPS IP**
   - **SSH 端口**（搬瓦工常给非 22 端口）
   - **root 密码**

> 💡 拿不到 CN2 GIA-E 也别纠结，普通 KVM 美西 VPS 也能跑通这套方案，**线路 ≠ IP 信誉**。Claude / OpenAI 的可达性主要看 IP 是否被它们列入机房 IP 黑名单，CN2 帮不上忙。

---

### 第二步：SSH 登录 VPS

> ⚠️ **前置条件**：本机当前已有可用代理（任意），否则国内到美国 VPS 的 SSH 在晚高峰可能被运营商干扰超时。

**macOS / Linux**（打开终端）：

```bash
ssh root@<YOUR_VPS_IP> -p <SSH_PORT>
```

**Windows**（打开 PowerShell 或 cmd）：

```bash
ssh root@<YOUR_VPS_IP> -p <SSH_PORT>
```

第一次连接：

1. 提示 `Are you sure you want to continue connecting (yes/no)?` → 输入 `yes` 回车
2. 提示 `password:` → **右键粘贴 root 密码**（粘贴后看不到任何字符是正常的）→ 回车
3. 看到 `root@server:~#`（以 `#` 结尾）= 登录成功

---

### 第三步：在 VPS 上安装 S-UI 并建节点

S-UI 是一个网页面板，帮你在 VPS 上图形化创建 VLESS-Reality / TUIC 节点，**省去手写 sing-box / Xray JSON 的麻烦**。

#### 3.1 执行 S-UI 安装脚本

> S-UI 的官方一键安装脚本会随版本更新，使用前到 [S-UI GitHub](https://github.com/alireza0/s-ui) 拿最新的 `install.sh` 命令。这里展示典型流程：

```bash
bash <(curl -Ls https://raw.githubusercontent.com/alireza0/s-ui/master/install.sh)
```

- 跑 3-5 分钟
- 出现 `y/n` 提示时直接回车接受默认
- **安装完成后终端会输出关键信息，立刻复制保存**：

```text
S-UI 面板访问 URL（含 IP、端口、随机路径）
S-UI 用户名
S-UI 密码
S-UI 面板端口
S-UI 访问路径（随机字符串，不要丢）
```

#### 3.2 用 Reality 探针挑一个延迟低的 SNI 域名

S-UI 自带一个域名探针脚本，跑出来后选一个延迟低的（如 `www.icloud.com`、`www.cloudflare.com`、`addons.mozilla.org` 这类大型公网站点）作为 Reality 的 **SNI / 握手服务器**。**记下来这个域名，后面会填两次。**

#### 3.3 通过 SSH 隧道访问 S-UI 后台

S-UI 默认**不在公网开放面板**，必须用 SSH 端口转发把 VPS 的面板端口映射到本地：

先 `exit` 退出当前 SSH，然后在本地终端跑：

```bash
ssh -L 2096:127.0.0.1:<PANEL_PORT> root@<YOUR_VPS_IP> -p <SSH_PORT>
```

> `2096` 是本地任意未占用端口；`<PANEL_PORT>` 是 §3.1 保存的面板端口。

再输一次 root 密码，看到 `#` = 隧道已建立。**这个终端窗口要一直开着**，关掉 = 面板访问中断。

把 §3.1 保存的 URL 里的 VPS IP 改成 `127.0.0.1`，浏览器打开：

```
http://127.0.0.1:2096/<RANDOM_PATH>
```

用 §3.1 的用户名密码登录，进面板后**切换为简体中文**。

#### 3.4 在 S-UI 里建 VLESS-Reality 节点

**TLS 设置 → 添加 Reality 模板**：

| 字段 | 填法 |
|------|------|
| 类型 | `reality` |
| 名称 | `reality-icloud`（随意） |
| **SNI** | §3.2 选定的低延迟域名 |
| **握手服务器** | **同一个域名** |
| 公钥 / 私钥 | 点"生成"自动产生 |
| UTLS | 启用 |
| 浏览器指纹 | `chrome` |

保存。

**入站管理 → 添加 VLESS 入站**：

| 字段 | 填法 |
|------|------|
| 类型 | `vless` |
| 端口 | `443` |
| TLS 模板 | 选刚才的 `reality-icloud` |

保存。

#### 3.5 在 S-UI 里建 TUIC 节点（备用）

**TLS 设置 → 添加自签 TLS 模板**：

| 字段 | 填法 |
|------|------|
| 类型 | 普通 TLS（不是 reality） |
| 名称 | `tls-self` |
| 证书 / 私钥 | 点"生成证书和私钥" |
| 允许不安全 | 启用 |
| ALPN | 启用（`h3, h2, http/1.1`） |
| SNI | 启用，填同一个低延迟域名 |

保存。

**入站管理 → 添加 TUIC 入站**：

| 字段 | 填法 |
|------|------|
| 类型 | `tuic` |
| 端口 | `443` |
| 拥塞控制 | `bbr` |
| TLS 模板 | 选 `tls-self` |

保存。

> ⚠️ VLESS 和 TUIC 都监听 443，但一个 TCP、一个 UDP，**不冲突**。

#### 3.6 建用户并导出节点

**用户管理 → 添加**：勾选刚才创建的 VLESS 和 TUIC 入站 → 保存。

在用户列表里找到这个用户 → 点二维码图标 → 选"链接"：

- 会看到两个二维码 / 链接，分别是 VLESS 和 TUIC
- **点击二维码 = 复制对应链接**

格式类似：

```text
vless://<UUID>@<HOST>:443?security=reality&pbk=<PUBKEY>&sni=<SNI>&sid=<SHORT_ID>&fp=chrome&type=tcp&flow=xtls-rprx-vision#...
tuic://<UUID>:<PASSWORD>@<HOST>:443?congestion_control=bbr&alpn=h3,h2&sni=<SNI>&allow_insecure=1#...
```

> ⚠️ **S-UI 导出的链接里 `<HOST>` 可能是占位符或内网 IP**，导入客户端后必须把"地址"字段改成你 VPS 的**公网 IP**。

把这两条链接保存好，下面要用。

---

### 第四步：购买美国住宅 IP（账号密码鉴权）

#### 4.1 挑服务商

任何提供「**美国静态住宅 + 账号密码鉴权 + HTTP / SOCKS5 协议**」的服务商都可以。常见选项：

- **Webshare**：$3-6 / 月起，套餐里能选 Static Residential，鉴权可选账号密码
- **IPRoyal**、**Bright Data**：贵但稳，企业向
- 其他口碑稳的均可

**关键要求**：

- ✅ **静态长效**（同一个 IP 至少能持续用一周）
- ✅ **账号密码鉴权**（不要选 IP 白名单，否则你每个出口设备都得维护白名单）
- ✅ **HTTP 或 SOCKS5 协议**（Clash Verge Rev 都支持，本方案默认用 HTTP）

#### 4.2 拿到凭证

注册后在控制台找到代理凭证，保存：

```text
住宅代理服务器 IP: <RESIDENTIAL_IP>
端口: <RESIDENTIAL_PORT>
用户名: <RESIDENTIAL_USER>
密码: <RESIDENTIAL_PASSWORD>
协议: HTTP
```

> 💡 控制台里通常能换 IP（IP rotation），**用静态长效套餐**则每月（或更久）才换一次。

#### 4.3 验证住宅 IP 可达

回到本地终端（确保此时本机已通过你现有的代理翻出去）：

```bash
curl -x http://<RESIDENTIAL_USER>:<RESIDENTIAL_PASSWORD>@<RESIDENTIAL_IP>:<RESIDENTIAL_PORT> https://ipinfo.io/json
```

应该返回一段 JSON，里面：

- `ip` 是住宅代理的出口 IP
- `org` 字段会写明是 ISP（如 `AT&T Services, Inc.`、`Verizon` 等），**不是 datacenter**
- `country` 是 `US`

如果 `org` 显示 `Webshare`、`Cogent Communications` 这种数据中心运营商，**说明你买错套餐了**（买成了普通代理而非住宅），找服务商客服换套餐。

---

### 第五步：客户端配置 — Clash Verge Rev

> macOS、Windows、Linux 都用同一个客户端，配置文件也是同一份 YAML，下面这一节通用。

#### 5.1 安装并打开 Clash Verge Rev

从 [Clash Verge Rev Releases](https://github.com/clash-verge-rev/clash-verge-rev/releases) 下载对应平台的安装包：

| 平台 | 安装包 |
|------|--------|
| macOS（Apple Silicon） | `Clash.Verge_*_aarch64.dmg` |
| macOS（Intel） | `Clash.Verge_*_x64.dmg` |
| Windows | `Clash.Verge_*_x64-setup.exe` |
| Linux | `.deb` / `.rpm` / `.AppImage` |

安装后启动一次，授权 Helper / 服务（首次会要求输系统密码）。

#### 5.2 在 **设置** 里确认

- ✅ **TUN 模式（虚拟网卡）**：开启
- ✅ **系统代理**：开启
- ✅ **IPv6**：**关闭**（重要！否则 TUN 只建 IPv6 网卡，IPv4 流量不被接管）
- ✅ **服务模式**：已安装（macOS 上 TUN 依赖此服务；Windows 上首次启动会自动注册）
- ✅ **代理模式**：Rule

#### 5.3 导入配置

**Profiles → New Profile → Type: Local**，选择你自己保存的本地配置文件。

```
VPS-only.local.yaml
```

如果是第一次配置，可以新建一份本地 YAML，内容参考下面的 [Clash 完整配置示例](#clash-完整配置示例)。

> ⚠️ **公开分享时只保留模板，不要分享填入真实值后的配置文件。** 需要替换的真实值包括：VPS IP、UUID、Reality public-key、short-id、SNI、TUIC password、住宅代理的 IP/端口/用户名/密码。

点击 **Use**。

---

### 第六步：验证

#### 验证 1：VPS 出口

打开浏览器无痕窗口：

```
https://ipinfo.io
```

应该显示**你的 VPS IP**（数据中心，`org` 字段是 VPS 服务商名，如 `IT7 Networks Inc`、`AS-CHOOPA`）。

#### 验证 2：Claude 走住宅 IP

新开无痕窗口：

```
https://claude.ai/api/ipinfo
```

或在 Clash Verge **连接** 页面访问 `claude.ai` 后看链路：

| 主机 | 出站 | 是否正确 |
|------|------|----------|
| `claude.ai:443` | `AI-Residential` → `US-Residential-Webshare` | ✅ 走住宅 |
| `chatgpt.com:443` | `Proxy` → `vless-reailty` | ✅ 走 VPS |
| `www.google.com:443` | `Proxy` → `vless-reailty` | ✅ 走 VPS |

#### 验证 3：命令行

```bash
# 不走 claude 域名 → VPS 出口
curl -s https://api.ipify.org

# 模拟 claude.ai 流量 → 住宅 IP 出口
curl -sH "Host: claude.ai" https://claude.ai/cdn-cgi/trace | grep ip=
```

两次的 IP **必须不一样**：一个是 VPS IP，一个是住宅 IP。

---

## Clash 完整配置示例

> 把所有 `<...>` 占位符替换成你自己的真实值。

```yaml
mixed-port: 7897
allow-lan: false
mode: rule
log-level: info
external-controller: 127.0.0.1:9090

tun:
  enable: true
  stack: system
  auto-route: true
  auto-detect-interface: true
  dns-hijack:
    - any:53

dns:
  enable: true
  ipv6: false
  enhanced-mode: fake-ip
  fake-ip-range: 198.18.0.1/16
  default-nameserver:
    - 8.8.8.8
    - 1.1.1.1
  nameserver:
    - https://doh.pub/dns-query
    - https://1.0.0.1/dns-query
  fallback:
    - tcp://9.9.9.9:53
  fake-ip-filter:
    - "*.lan"
    - localhost
    - "*.local"

rules:
  - GEOIP,Private,DIRECT
  # ===== Claude 系列 → 住宅 IP =====
  - DOMAIN-SUFFIX,claude.ai,AI-Residential
  - DOMAIN-SUFFIX,anthropic.com,AI-Residential
  - DOMAIN-SUFFIX,anthropic-static.com,AI-Residential
  - DOMAIN-SUFFIX,claudeusercontent.com,AI-Residential
  # ===== 国内字节系应用 → 直连（避免 Doubao 等被代理误伤）=====
  - DOMAIN-SUFFIX,doubao.com,DIRECT
  - DOMAIN-SUFFIX,doubao.com.cn,DIRECT
  - DOMAIN-SUFFIX,bytedance.com,DIRECT
  - DOMAIN-SUFFIX,bytecdn.cn,DIRECT
  - DOMAIN-SUFFIX,byteimg.com,DIRECT
  - DOMAIN-SUFFIX,bytetos.com,DIRECT
  - DOMAIN-SUFFIX,ibytedtos.com,DIRECT
  - DOMAIN-SUFFIX,snssdk.com,DIRECT
  - DOMAIN-SUFFIX,volces.com,DIRECT
  - DOMAIN-SUFFIX,volcengine.com,DIRECT
  - DOMAIN-SUFFIX,douyin.com,DIRECT
  - DOMAIN-SUFFIX,toutiao.com,DIRECT
  # ===== 兜底 =====
  - GEOSITE,CN,DIRECT
  - GEOIP,CN,DIRECT
  - MATCH,Proxy

proxies:
  # 1. 美国住宅 IP（账号密码鉴权，type: http）
  - name: US-Residential
    type: http
    server: <RESIDENTIAL_IP>
    port: <RESIDENTIAL_PORT>
    username: <RESIDENTIAL_USER>
    password: <RESIDENTIAL_PASSWORD>

  # 2. VLESS-Reality 主节点
  - name: vless-reality
    type: vless
    server: <YOUR_VPS_IP>
    port: 443
    uuid: <YOUR_UUID>
    flow: xtls-rprx-vision
    tls: true
    servername: <SNI_DOMAIN>
    client-fingerprint: chrome
    reality-opts:
      public-key: <YOUR_REALITY_PUBLIC_KEY>
      short-id: "<YOUR_SHORT_ID>"

  # 3. TUIC 备用节点
  - name: tuic-443
    type: tuic
    server: <YOUR_VPS_IP>
    port: 443
    uuid: <YOUR_UUID>
    password: <YOUR_TUIC_PASSWORD>
    servername: <SNI_DOMAIN>
    tls: true
    skip-cert-verify: true
    alpn:
      - h3
      - h2
      - http/1.1
    congestion-controller: bbr

proxy-groups:
  - name: AI-Residential
    type: select
    proxies:
      - US-Residential
      - Proxy            # 兜底：住宅挂了走 VPS
      - DIRECT

  - name: Proxy
    type: select
    proxies:
      - Auto
      - vless-reality
      - tuic-443

  - name: Auto
    type: url-test
    proxies:
      - vless-reality
      - tuic-443
    url: http://www.gstatic.com/generate_204
    interval: 300
    tolerance: 50
```

---

## 规则语法说明

### DOMAIN-SUFFIX（推荐，99% 场景用它）

匹配以指定字符串**结尾**的域名：

| 域名示例 | `DOMAIN-SUFFIX,claude.ai` 是否命中 |
|----------|-----------------------------------|
| `claude.ai` | ✅ |
| `api.claude.ai` | ✅ |
| `notclaude.ai` | ❌（非独立前缀） |

### DOMAIN-KEYWORD（慎用）

匹配域名中任意位置包含关键词，**容易误伤**：

| 域名示例 | `DOMAIN-KEYWORD,claude` 是否命中 |
|----------|---------------------------------|
| `claude.ai` | ✅ |
| `claude-fanpage.example.com` | ⚠️ 命中（钓鱼网站也命中） |

**严禁对 `google` / `api` / `www` 这类通用词用 KEYWORD**。

---

## 常见问题

<details>
<summary><b>Q: claude.ai 还是显示 Cloudflare challenge / unable to connect</b></summary>

1. 检查 Clash「连接」页面 → 访问 `claude.ai` 时链路应该是 `AI-Residential / US-Residential`
2. 命令行测一下住宅 IP 是否本身可用：
   ```bash
   curl -x http://<USER>:<PASS>@<RES_IP>:<RES_PORT> https://ipinfo.io/json
   ```
   `org` 字段应该是真实 ISP（AT&T / Verizon / Comcast / Spectrum 等）
3. 如果住宅 IP 的 `org` 是数据中心运营商（如 `Cogent`、`OVH`、`Hetzner`、`Webshare`），说明你买的是**普通代理而非住宅**，找服务商换套餐
4. 如果住宅 IP 已经被 Claude 拉黑，在服务商控制台**换一个 IP**，然后更新你本地配置里的住宅代理 `server` / `port`
</details>

<details>
<summary><b>Q: VPS 直连慢 / 晚高峰丢包</b></summary>

1. 优先用 VLESS-Reality（TCP）；如果不通切到 TUIC（UDP，QUIC 协议，部分网络对 UDP 限制大反而更慢）
2. 在搬瓦工 KiwiVM 后台**免费迁移机房**（DC6 ↔ DC9 ↔ 日本软银等，每月一次免费）
3. 长期晚高峰差 → 考虑换商家或买 CN2 GIA 线路
</details>

<details>
<summary><b>Q: Clash TUN 模式开了但终端不走代理</b></summary>

1. 检查「服务模式」是否已安装（首页能看到「服务模式 ✅」）
2. **关闭 IPv6**（设置 → IPv6 = 关闭）
3. 重启 TUN：关 → 开 → 输密码授权
4. 验证：`ifconfig | grep -A 3 utun` 应能看到 `inet 198.18.0.1`
</details>

<details>
<summary><b>Q: Doubao 语音 / 抖音卡住</b></summary>

字节系应用对代理敏感，**必须走 DIRECT**。配置模板里的字节系 DOMAIN-SUFFIX → DIRECT 规则可以直接保留。如果还卡，检查是否有 `MATCH,Proxy` 写在字节规则前面（应该在后面）。
</details>

<details>
<summary><b>Q: Clash 里 VLESS-Reality 节点连不上</b></summary>

1. **检查 server 字段**：S-UI 导出的链接里 `<HOST>` 经常是占位符或 `127.0.0.1`，写进 Clash 配置时必须是 VPS 公网 IP
2. **public-key / short-id 抄漏一位**：从 S-UI 用户管理页**复制链接而不是手抄**，URL-decode 后核对
3. **SNI 与服务端不一致**：`servername` 必须和 S-UI Reality 模板里的 SNI 完全相同
4. **TUIC `skip-cert-verify` 没开**：模板用自签证书，必须 `skip-cert-verify: true`

</details>

<details>
<summary><b>Q: 如何在 VPS 上看 S-UI / sing-box 的实时日志</b></summary>

SSH 到 VPS:

```bash
journalctl -u sing-box -f
# 或 S-UI 主进程
journalctl -u s-ui -f
```

按 `Ctrl+C` 退出。
</details>

<details>
<summary><b>Q: 我能不能把住宅 IP 也用在 Twitter / Instagram / ChatGPT 上？</b></summary>

**可以，但通常没必要**。这些站点的 Cloudflare 策略比 `claude.ai` 宽松，VPS 直连完全够用；而住宅 IP 通常按流量计费，省着用。如果某个账号反复被风控，可以把对应域名加进 `AI-Residential` 规则组。
</details>

---

## 安全建议

### 🔐 VPS

- **强密码 / 改 SSH 端口 / 禁用 root 密码登录**（用 SSH key）：
  ```bash
  sed -i 's/^#*PasswordAuthentication.*/PasswordAuthentication no/' /etc/ssh/sshd_config
  systemctl restart ssh
  ```
- **只开放必要端口**：22（或自定义 SSH 端口）+ 443（VLESS/TUIC）
- **S-UI 面板端口绝对不要开到公网**，永远通过 SSH 隧道访问

### 🔒 凭证管理

- VPS root 密码、SSH 私钥、Reality public-key、UUID、TUIC password、住宅代理账号密码 → 全部用密码管理器（1Password / Bitwarden / KeePass）
- 公开分享时只放模板配置；填入真实值的本地配置文件不要提交到公开仓库或公开 fork

### 📡 网络

- **关闭 IPv6**：避免泄露真实 IP
- **禁用 WebRTC**：浏览器装 WebRTC Control 扩展
- 定期 `curl https://ipinfo.io/ip` 确认出口 IP 还是预期的那个

---

## 成本估算

| 项目 | 费用 | 频率 | 年化成本 |
|------|------|------|----------|
| 美国 VPS（搬瓦工 CN2 GIA-E 视频同款） | $169.99 | 年 | **$169.99** ⭐ |
| 美国静态住宅 IP（Webshare 等） | $3-6 | 月 | **~$36-72** |
| **总计** | | | **~$205.99-241.99 / 年** |

> 💰 如果选择视频同款 CN2 GIA-E，年化成本大约 **$206-242**。这不是最低价方案，优势主要在于 VPS 固定、线路质量更好、配置完全可控。想压低成本，可以换成普通美国 VPS，整体思路不变。代价是：
> - 自己要维护 VPS（重装 / 迁移 / 升级 S-UI）
> - 只解决 Claude 这一个被 Cloudflare 拦的场景，**社媒矩阵养号党仍然推荐三件套方案**

---

## 关键理解

### 核心原理

- **VPS = 主线翻墙**，IP 永久固定，承载所有非 Claude 流量
- **住宅 IP = 专攻 Claude**，因为 `claude.ai` 走 Cloudflare 严判机房 IP
- **两条出口在客户端按域名分流**，不存在链式跳转 → 链路简单、延迟低、单点故障互不影响
- 这是与"三件套链式代理"方案的根本区别：**我们不让流量绕一圈，而是按需走最短路径**

### 最常见的坑

- ❌ **买成了普通代理而非真住宅** → `ipinfo.io` 的 `org` 字段会出卖你，必须是真实 ISP 名称
- ❌ **住宅 IP 选了 IP 白名单鉴权** → 每换一个出口设备都得加白名单，维护成本爆炸；坚持选**账号密码鉴权**
- ❌ **IPv6 没关** → TUN 只建 IPv6 网卡，IPv4 流量不被接管
- ❌ **S-UI 节点链接里的地址是占位符** → 导入客户端后必须改成 VPS 公网 IP
- ❌ **字节系应用没设 DIRECT** → Doubao 语音、抖音会因为出海路径卡死

---

## 常用验证命令

```bash
# 当前出口 IP（claude 之外的流量 → VPS IP）
curl -s https://ipinfo.io/ip

# 详细信息（应看到美国 + 你 VPS 的 org）
curl -s https://ipinfo.io/json

# 单独测试住宅代理
curl -x "http://<USER>:<PASS>@<RES_IP>:<RES_PORT>" https://ipinfo.io/json

# 测试单独域名是否被分流到住宅 IP
curl -sL https://claude.ai/cdn-cgi/trace | grep ip=

# 一键测试关键服务连通性
for url in https://ipinfo.io/ip https://claude.ai https://chatgpt.com https://gemini.google.com https://x.com; do
  echo "Testing: $url"
  curl -o /dev/null -s -w "  HTTP %{http_code}  remote IP: %{remote_ip}\n" "$url"
done
```

---

## 本地文件建议

- `VPS-only.example.yaml` — 适合公开分享的模板配置，只保留 `<...>` 占位符
- `VPS-only.local.yaml` — 仅保存在自己电脑上的真实配置，填入 VPS、住宅代理和节点凭证
- `restore.sh` / `sync.sh` — 可选：用于在本地配置文件与 Clash Verge live config 之间同步，脚本里不要写死真实凭证
- `客户端代理配置.md` — 可选：客户端跑通后，记录 git / npm / pip / curl 等命令行工具的代理配置方法

---

## 🙏 致谢

本方案在两份开源教程的基础上整合改造而来，**强烈推荐先看完原始资料再回来对照本文档**，能更清楚每一步背后的取舍：

- 📺 **VPS + S-UI 搭建** ← 不良林《【零基础】2026 最新保姆级纯小白节点搭建教程》(YouTube)
  <https://www.youtube.com/watch?v=MgtOAVOXBWo>
  本文档 §第一步~§第三步（购买 VPS、SSH、安装 S-UI、建 VLESS-Reality / TUIC 节点）整体参照这份视频的流程，并补充了实际踩坑后的修正。
- 📘 **Clash + 美国住宅 IP 分流** ← `caseyjie-create/social-fixed-ip-guide`
  <https://github.com/caseyjie-create/social-fixed-ip-guide>
  本文档的整体结构、Clash 配置思路、规则语法说明都参考了这份指南。原方案是"机场 + VPS 跳板 + 住宅 IP 三层链式代理"，本文档在它基础上**去掉了机场环节、改用账号密码鉴权的住宅 IP（取消 VPS 跳板）**，把链路从三层降到两层。

### 用到的开源项目

- [Clash Verge Rev](https://github.com/clash-verge-rev/clash-verge-rev) — 跨平台 Clash 客户端
- [Mihomo](https://github.com/MetaCubeX/mihomo) — Clash 内核
- [S-UI](https://github.com/alireza0/s-ui) — VPS 端节点管理面板
- [BandwagonHost](https://bandwagonhost.com) — VPS 服务商示例

---

## ⚠️ 免责声明

本文档仅用于个人技术学习与网络调试记录。使用者应遵守所在地区法律法规与各服务商使用条款，因使用本方案产生的任何后果由使用者自行承担。
