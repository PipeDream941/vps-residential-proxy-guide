# AI CLI、IDE 与常用开发工具代理配置指南

很多同学配完 Clash Verge Rev 的 TUN 模式后，发现浏览器没问题，但 **Claude Code、Cursor、Git、curl 或终端里的 Node / Python 工具**依然偶尔超时、走错出口，或者在公司内网和海外 AI 服务之间打架。

本文总结半年实操沉淀出的客户端代理最佳实践，与 [templates/clash-verge-minimal.example.yaml](../templates/clash-verge-minimal.example.yaml) 和 [templates/clash-verge-advanced.example.yaml](../templates/clash-verge-advanced.example.yaml) 配套使用。

---

## 一、先选清端口：通用分流口 vs 专用隔离口

| 端口 | 类型 | 适用场景 | 路由行为 |
|---|---|---|---|
| `127.0.0.1:7897` | 通用混合端口（HTTP/SOCKS5） | 日常系统代理、Claude Code、Git、终端 | **按主规则表分流**：Claude/Cursor 走 `AI-Residential`，ChatGPT/Gemini/GitHub 走 `Proxy`，国内与内网走 `DIRECT` |
| `127.0.0.1:7896` | `claude-only` 专用入口（进阶模板） | 给明确配置了该代理的应用将**经该代理发出的请求**锁定住宅出口 | 跳过主规则表，默认走 `AI-Residential`（可在 `sub-rules` 里按需精确放行单个内网域名），且 `udp: false` |
| `127.0.0.1:7898` | `cursor-only` 专用入口（进阶模板） | 给 Cursor 中遵循代理设置的连接锁定住宅出口 | 跳过主规则表，默认走 `AI-Residential`，且 `udp: false` |

> ⚠️ **选端口与边界原则**：
> 1. 日常优先用 **`7897`**（既有规则分流，又不会把 GitHub / npm / 公司内网误送进按流量计费的住宅代理）。
> 2. 在应用里配置专用代理端口（`7896` / `7898`）**只约束实际遵循该代理设置的网络连接**；不读代理变量的子进程、硬编码直连或底层 UDP 仍依赖 TUN 与主规则表兜底，不能将其等价为操作系统级进程隔离。

---

## 二、Claude Code CLI

### 推荐做法：写入 `~/.claude/settings.json`

相比依赖全局终端环境变量或纯 TUN，把代理写进 Claude Code 自己的 `settings.json` 更可控，且不会影响其他终端程序：

```json
{
  "env": {
    "HTTP_PROXY": "http://127.0.0.1:7897",
    "HTTPS_PROXY": "http://127.0.0.1:7897",
    "ALL_PROXY": "socks5://127.0.0.1:7897"
  }
}
```

### 排查要点

1. **合并而非覆盖**：如果 `~/.claude/settings.json` 已有 `env` 字段，请把上面三个键合并进去，不要覆盖原有字段。
2. **需要访问公司内网或本地服务时**：加上 `NO_PROXY`（例如 `"NO_PROXY": "localhost,127.0.0.1,.corp.example"`）。
3. **验证是否走到住宅 IP**：
   - 在 Clash Verge「连接」页筛选 `anthropic.com` / `claude.ai` / `claude.com`，确认出站链路为 `AI-Residential → US-Residential-via-VPS`。
   - 终端运行：
     ```bash
     curl -q -sS --max-time 12 --noproxy '' -x http://127.0.0.1:7897 \
       -H 'anthropic-version: 2023-06-01' \
       -i https://api.anthropic.com/v1/models
     ```
     预期看到 **`HTTP/2 401`**（或 `HTTP/1.1 401`）、`content-type: application/json` 与响应体里的 `authentication_error`，说明已穿透 Cloudflare 到达 Anthropic 鉴权层。
4. **第三方 MCP 与插件域名**：如果你在 Claude Code 中接入了第三方 MCP 服务器或外部 API 网关，它们走的是 `7897` 的主规则表（通常命中 `MATCH,Proxy` 走 VPS，不会额外消耗住宅流量）。

---

## 三、Cursor IDE

### 1. 规则分流（推荐，默认生效）

在模板中已经覆盖 Cursor 的 5 个核心域名，并在其前方阻断 UDP：

- `cursor.sh`
- `cursor.com`
- `cursorapi.com`
- `cursor-cdn.com`
- `cursorvm.com`

同时在 `dns.nameserver-policy` 中让这 5 个域名的 DoH 解析也走 `#AI-Residential`。

### 2. Cursor 内置设置建议

如果你在使用 Cursor 时遇到流式输出卡顿或地区限制：

1. 在 Cursor 设置（`Settings`）中搜索 `HTTP/2` → 勾选 **Disable HTTP/2**（部分代理链下强制 HTTP/1.1 可显著减少长连接断流）。
2. 如希望把 Cursor 中遵循 IDE 代理设置的连接固定到住宅出口，可启用进阶模板中的 `127.0.0.1:7898`（`cursor-only`），并在 Cursor 设置中将 `http.proxy` 设为 `http://127.0.0.1:7898`（⚠️ 记得确认 Clash Verge 设置里的**独立 SOCKS 端口关闭**，避免和 `7898` 冲突）。
3. **扩展市场下载失败**：如安装 Anthropic 官方插件时被拦截，可同时取消进阶模板中 `anthropic.gallerycdn.vsassets.io` 与 `anthropic.gallery.vsassets.io` 的**路由规则与 DNS 策略**注释，让其一并走 `AI-Residential`。

---

## 四、ChatGPT 桌面 / 移动端与 Codex

实测中最常见的坑是：**网页版正常，桌面端 / 移动端却报 `Your region is not supported`**。

- **根因**：OpenAI 的特征开关接口（如 `ab.chatgpt.com`）优先尝试 **HTTP/3 (QUIC / UDP 443)**。如果客户端未接管 UDP 或发生直连回退，请求会带着真实国内 IP 出去。
- **解法**：模板中已内置：
  ```yaml
  - AND,((NETWORK,UDP),(DST-PORT,443),(DOMAIN-SUFFIX,chatgpt.com)),REJECT
  - AND,((NETWORK,UDP),(DST-PORT,443),(DOMAIN-SUFFIX,openai.com)),REJECT
  - DOMAIN-SUFFIX,chatgpt.com,Proxy
  - DOMAIN-SUFFIX,openai.com,Proxy
  - DOMAIN-SUFFIX,oaistatic.com,Proxy
  - DOMAIN-SUFFIX,oaiusercontent.com,Proxy
  ```
- **为什么默认不走住宅 IP？** 经实测，部分高性价比静态住宅 IP 段（例如 Webshare 部分池段）在 `chatgpt.com` 上反而比干净的自建美国 VPS 更容易吃 403，且走 VPS 延迟低 30–50%，不消耗住宅流量。如某天你的 VPS 被 OpenAI 风控，再手动把上面 4 条切到 `AI-Residential` 即可。

---

## 五、Git / 终端 / 包管理器

### Git（区分 GitHub 与公司内网 GitLab）

注意：**Git 的 HTTPS 请求同样读取 `[http]` 段配置（不存在生效的独立 `[https]` 配置段）**。如果同时使用公司内网 GitLab，务必不要让内网域名走代理：

```ini
# 方式 A（推荐）：仅对 GitHub 走代理，不影响公司内网 GitLab / Gitee
[http "https://github.com"]
    proxy = http://127.0.0.1:7897

# 方式 B：全局走代理，单独清空公司内网域名的代理配置
# [http]
#     proxy = http://127.0.0.1:7897
# [http "https://git.corp.example"]
#     proxy =
```

> 走 SSH 拉取 GitHub（`git@github.com:...`）时，如果 22 端口不稳定，可以在 `~/.ssh/config` 中改为 443 端口走 `ssh.github.com`，或通过 `ProxyCommand nc -X 5 -x 127.0.0.1:7897 %h %p` 走本地 SOCKS5。

### Shell 按需开关代理函数（zsh / bash，自动保存与恢复原环境）

不建议在 `~/.zshrc` 里永久全局 `export HTTPS_PROXY=...`（容易干扰内网脚本和本地服务），推荐配一组会**保存并恢复原有代理和 `NO_PROXY` 状态**的函数：

```bash
# 兼容 bash / zsh：分别记录各变量的存在性、原值与导出状态，避免哨兵值冲突或误导出未导出变量
_PROXY_VARS=(HTTP_PROXY HTTPS_PROXY ALL_PROXY NO_PROXY http_proxy https_proxy all_proxy no_proxy)

proxy_on() {
  local v decl
  if [[ -z "${_PROXY_SAVED:-}" ]]; then
    _PROXY_SAVED=1
    for v in "${_PROXY_VARS[@]}"; do
      if eval "[[ -n \"\${${v}+x}\" ]]"; then
        eval "_ORIG_SET_${v}=1"
        eval "_ORIG_VAL_${v}=\"\$${v}\""
        decl="$(typeset -p "$v" 2>/dev/null || true)"
        if [[ "$decl" == *" -x "* || "$decl" == "export "* || "$decl" == "declare -x "* ]]; then
          eval "_ORIG_EXP_${v}=1"
        else
          eval "_ORIG_EXP_${v}=0"
        fi
      else
        eval "_ORIG_SET_${v}=0"
        eval "_ORIG_EXP_${v}=0"
      fi
    done
  fi
  export HTTP_PROXY="http://127.0.0.1:7897"
  export HTTPS_PROXY="http://127.0.0.1:7897"
  export ALL_PROXY="socks5://127.0.0.1:7897"
  export NO_PROXY="localhost,127.0.0.1,::1,.local,.corp.example"
  export http_proxy="$HTTP_PROXY"
  export https_proxy="$HTTPS_PROXY"
  export all_proxy="$ALL_PROXY"
  export no_proxy="$NO_PROXY"
  echo "Proxy ON -> 127.0.0.1:7897"
}

proxy_off() {
  local v was_set was_exp orig_val
  if [[ -z "${_PROXY_SAVED:-}" ]]; then
    echo "Proxy was not enabled by proxy_on; existing environment left untouched."
    return 0
  fi
  for v in "${_PROXY_VARS[@]}"; do
    eval "was_set=\$_ORIG_SET_${v}"
    eval "was_exp=\$_ORIG_EXP_${v}"
    unset "$v"
    if [[ "$was_set" == "1" ]]; then
      eval "orig_val=\$_ORIG_VAL_${v}"
      if [[ "$was_exp" == "1" ]]; then
        export "${v}=${orig_val}"
      else
        eval "${v}=\"\$orig_val\""
      fi
    fi
    unset "_ORIG_SET_${v}" "_ORIG_EXP_${v}" "_ORIG_VAL_${v}"
  done
  unset _PROXY_SAVED
  echo "Proxy OFF (restored previous environment)"
}
```

### npm / pip / uv

- 模板默认把 `npmjs.com` / `npmjs.org` 设为 `DIRECT`，避免装依赖跑爆 VPS 流量；如果你所在网络直连 npm 官方源较慢，可以改用国内镜像或删掉这两条直连规则。
- `pip` / `uv` / `Homebrew` 默认都会遵循 `HTTP_PROXY` / `HTTPS_PROXY` 环境变量，或者直接由 Clash Verge TUN 接管。

---

## 六、浏览器防泄漏检查清单

在使用 `claude.ai` 等对风控敏感的网页前，建议做一次 30 秒体检：

1. **关闭浏览器自带 DoH（安全 DNS）**：Chrome / Edge / Firefox 开启独立 DoH 后可能绕过 Clash 的 `dns-hijack: [any:53]` 和 `nameserver-policy`。
2. **IP 与地理一致性**：无痕窗口打开 `https://ipinfo.io`（应显示 VPS IP）和 `https://claude.ai/cdn-cgi/trace`（应显示美国住宅 IP，两者不同）。
3. **WebRTC 防泄漏**：安装 WebRTC Control 类扩展，或将浏览器 WebRTC 策略限制为禁用非代理 UDP，避免暴露内网/公网真实 IP。
4. **DNS 与 IPv6 泄漏测试**：访问 `https://browserleaks.com/dns` 和 `https://test-ipv6.com`，确认海外请求未泄漏国内运营商 DNS 或本机直连原生 IPv6。
