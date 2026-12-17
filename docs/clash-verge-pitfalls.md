# Clash Verge Rev (v2.5+ / Mihomo) 实战进阶与排雷手册

这份手册记录了过去半年在 macOS（Clash Verge Rev `2.5.x` + Mihomo `v1.19.x`）长期实战中真实踩过的 8 个高发大坑——尤其是那些**“YAML 明明写对了，但运行起来就是不生效”**的玄学问题。

---

## 坑 1：Clash Verge UI 设置会静默覆写你的 Profile YAML

在 Clash Verge Rev 里，最终交给 Mihomo 内核运行的文件是合并生成后的 `clash-verge.yaml`，**不是你导入的原始 Profile YAML**。应用设置页里的开关优先级高于 Profile 原文：

| 配置项 | 常见现象 | 正确处理 |
|---|---|---|
| **DNS 覆写开关**（设置 → DNS 设置） | Profile 里辛苦写了 `nameserver-policy`，但 Claude 的 DNS 依然没走 `#AI-Residential` | **务必保持“DNS 覆写”关闭**！开启后 Verge 会用 `dns_config.yaml` 盖掉 Profile 里的整个 `dns:` 块 |
| **TUN 栈（`tun.stack`）** | Profile 里写的是 `system`，运行态实际跑的是 `gvisor` | 在设置 → 虚拟网卡设置里统一核对；复核以运行态为准 |
| **IPv6 开关** | Profile 里写了 `dns.ipv6: false`，但 UI 里开了 IPv6，最终合并配置里 `ipv6` 和 `dns.ipv6` 都会变成 `true` | 如果确认环境无需 IPv6，在 Clash Verge UI 设置里关闭 IPv6；若开启，务必实测不会泄露本机直连原生 IPv6 |

**核对方法**：查看生成的合并文件，或直接查运行态内核（见坑 7）：
- macOS 数据目录：`~/Library/Application Support/io.github.clash-verge-rev.clash-verge-rev/`
- 合并产物：`clash-verge.yaml`

---

## 坑 2：HTTP 住宅代理不转发 UDP + QUIC 静默泄漏

很多用户只写了 `DOMAIN-SUFFIX,claude.ai,AI-Residential`，但遇到两个问题：

1. **Claude / Cursor 加载慢、间歇断流**：现代浏览器和 Electron 客户端默认尝试 HTTP/3 (QUIC over UDP)。而 `type: http` 的住宅代理**不支持转发 UDP**，连接会先等待 UDP 超时再尝试降级 TCP，甚至意外走错路由。
2. **ChatGPT 报 `Your region is not supported`**：桌面端 / 移动端访问 `ab.chatgpt.com` 时会优先尝试 UDP/443 (QUIC)，若泄漏走直连就会暴露国内 IP。

**解法**：在对应域名分流规则**之前**显式 `REJECT` UDP，促使支持回退的客户端尽快降级到 HTTPS over TCP（具体回退速度取决于客户端实现）：

```yaml
# Claude / Cursor：全域拒 UDP
- AND,((NETWORK,UDP),(DOMAIN-SUFFIX,claude.ai)),REJECT
- AND,((NETWORK,UDP),(DOMAIN-SUFFIX,cursor.com)),REJECT

# ChatGPT / OpenAI：拒 UDP/443 (QUIC)
- AND,((NETWORK,UDP),(DST-PORT,443),(DOMAIN-SUFFIX,chatgpt.com)),REJECT
- AND,((NETWORK,UDP),(DST-PORT,443),(DOMAIN-SUFFIX,openai.com)),REJECT
```

---

## 坑 3：出口是美国住宅 IP，但 DNS 解析仍在国内（地理错位）

如果只配国内 DoH 而不配 `nameserver-policy`，访问 `claude.ai` 时域名可能先被国内 DNS 解析，带来两类问题：
- 拿到非最优 CDN 节点或被污染 IP；
- DNS 解析来源与住宅 IP 所在地区不一致，增加风控概率。

**解法**：
1. 利用 Mihomo 的 `nameserver-policy` + `#代理组名` 语法，把 AI 域名的 DoH 查询本身也绑定到 `AI-Residential` 出口；
2. 默认 `nameserver` 指向 `https://1.0.0.1/dns-query#Proxy`（不留明文 TCP fallback），`geosite:cn` 等国内域名显式指向 `#DIRECT`；
3. **显式开启 `direct-nameserver-follow-policy: true`**：Mihomo 中 `direct-nameserver` 默认**不遵循** `nameserver-policy`，若不开启此项，命中 `DIRECT` 规则的公司内网域名可能会绕过你在 `nameserver-policy` 里指定的内网 DNS，直接跑去问公网 `direct-nameserver`！

```yaml
dns:
  proxy-server-nameserver:
    - https://doh.pub/dns-query
  direct-nameserver:
    - https://223.5.5.5/dns-query#DIRECT
  direct-nameserver-follow-policy: true
  nameserver:
    - https://1.0.0.1/dns-query#Proxy
  nameserver-policy:
    "+.claude.ai":
      - https://1.0.0.1/dns-query#AI-Residential
    "+.anthropic.com":
      - https://1.0.0.1/dns-query#AI-Residential
    "+.cursor.com":
      - https://1.0.0.1/dns-query#AI-Residential
    "geosite:cn":
      - https://223.5.5.5/dns-query#DIRECT
```

> ⚠️ 注意：`#` 后面的名称必须与 `proxy-groups` 里的组名**完全一致**。一旦你改了策略组名，别忘了同步修改 `nameserver-policy`！同时注意在浏览器里关闭自带 DoH，否则浏览器可能绕过本地 DNS 接管。

---

## 坑 4：硬编码 IP 的国产应用绕过域名规则（以豆包输入法为例）

部分国产语音/IM/桌面客户端（如 `DoubaoIme`）不会先查 DNS，而是直接向内置 IP 发起 TLS 连接。此时：
- `DOMAIN-SUFFIX,doubao.com,DIRECT` 根本匹配不到；
- 流量掉进 `MATCH,Proxy` 绕道美国 VPS，导致语音识别转圈、卡死或频繁断连。

**解法：三层保险**

1. **开启域名嗅探 (`sniffer`)**：从 TLS SNI / HTTP Host / QUIC 中还原域名，重新走域名规则匹配；同时必须通过 `skip-domain` 放过 `Mijia Cloud` 和 `+.push.apple.com`（否则苹果推送和米家设备易异常）。
2. **开启进程识别 (`find-process-mode: always`)**：允许按二进制进程名或安装路径兜底直连。
3. **进程规则 + 域名规则叠加**：
   ```yaml
   - PROCESS-NAME,DoubaoIme,DIRECT
   - PROCESS-PATH-REGEX,^/Library/Input Methods/DoubaoIme[.]app/,DIRECT
   ```

---

## 坑 5：Clash Verge 全局扩展与单配置扩展的 3 个高危雷区

Clash Verge Rev 支持在「订阅页」配置全局扩展（Global Merge / Global Script）和单配置扩展（Merge / Script / Rules）。非常好用，但踩坑成本极高：

### 雷区 A：Rules `prepend` 里写了 `MATCH`
> 真实事故：在某次调试中把 `MATCH,AI-Residential` 写进了单配置的 Rules `prepend`，导致主配置里后面的所有国内直连、ChatGPT、字节系规则**全部被吞掉**，所有流量瞬间全走昂贵的住宅代理！

**铁律**：`prepend` 里只放精确前置规则，**永远不要写 `MATCH`**。

### 雷区 B：全局 `Script.js` 无条件引用某个策略组名
如果你在全局 `Script.js` 里直接写 `config.rules.unshift("DOMAIN,gemini.google.com,Proxy")`，一旦哪天临时切换到另一份备用配置（里面没有名为 `Proxy` 的策略组），Mihomo 校验规则会直接报错无法启动。

**正确写法**：做完整类型校验并确认目标策略组或节点存在后再注入。可直接复用模板 [templates/global-script-safe-rule.example.js](../templates/global-script-safe-rule.example.js)。

### 雷区 C：重启客户端后手动选中的节点被重置
在全局扩展 **Merge** 中加入以下两行即可持久化选组状态（模板见 [templates/global-merge.example.yaml](../templates/global-merge.example.yaml)）：

```yaml
profile:
  store-selected: true
```

### 附：公司内网域名共存的最佳方式
不要直接把公司内网域名硬编码进可共享的主模板里，建议放到对应 Profile 的**单配置扩展 Script**中，参考 [templates/profile-script-intranet.example.js](../templates/profile-script-intranet.example.js)（未替换占位符时会自动跳过），一次性安全注入：
1. `DOMAIN,<internal-host>,DIRECT`（前置直连并清理同域旧规则）
2. `dns.direct-nameserver-follow-policy = true` + `dns.nameserver-policy[<internal-host>] = ["<corp-dns-ip>"]`
3. 仅在 `fake-ip-filter-mode` 为 `blacklist` 模式时向 `dns.fake-ip-filter` 追加该裸域名（`whitelist` 语义相反，`rule` 模式需要规则语法，均不自动追加）

---

## 坑 6：自定义 `listeners` 与 Clash Verge 默认端口冲突

进阶模板通过 Mihomo 的 `listeners` 暴露了两个仅绑定回环地址的专用入口：
- `127.0.0.1:7896`（`claude-only`）
- `127.0.0.1:7898`（`cursor-only`）

**高频撞车点**：Clash Verge Rev 设置里“独立 SOCKS 端口”的默认端口号**恰好也是 `7898`**！
如果同时开启独立 SOCKS 端口和 `cursor-only` listener，端口绑定会冲突导致内核启动失败或行为异常。

**解决**：在 Clash Verge「设置 → 端口设置」中，只保留混合端口 `7897`，保持独立的 HTTP / SOCKS / Redir 端口关闭；或者将 `cursor-only` 改到其他空闲端口（如 `7895`）。

---

## 坑 7：不开 HTTP 9090 端口，如何安全审计内核真实运行态？

新版 Clash Verge Rev 默认关闭了 HTTP `external-controller`（注意：它与 `allow-lan` 是两个独立配置，需单独确认关闭或仅绑定本机加 `secret`），改用本机 **Unix Domain Socket** 与 Mihomo 服务通信。

你可以直接通过该 Socket **只读查询**内核当前真正生效的配置、选组与规则顺序（需安装 `jq`；务必加 `--noproxy '*'` 防止本机 `HTTP_PROXY` 拦截 `localhost` 请求，并加 `--max-time` 防阻塞）：

```bash
# macOS 服务模式默认专属 Socket 路径（不要盲信共享 /tmp 下未知属主的 Socket）
SOCK="/var/run/clash-verge-service/users/$(id -u)/verge-mihomo.sock"

# 1. 查看运行态核心参数（确认 mode / ipv6 / tun.stack）
curl -q -fsS --noproxy '*' --max-time 10 --unix-socket "$SOCK" http://localhost/configs \
  | jq '{mode, "mixed-port", "allow-lan", ipv6, tun}'

# 如需核实 HTTP 控制端口（如 9090 / 9097）未对外监听，直接查系统实际监听端口（区分无监听与命令报错）：
LSOF_OUT=""
LSOF_RC=0
LSOF_OUT="$(lsof -nP -iTCP:9090 -iTCP:9097 -sTCP:LISTEN 2>&1)" || LSOF_RC=$?
if [[ "$LSOF_RC" -eq 0 ]]; then
  printf '%s\n' "$LSOF_OUT"
elif [[ "$LSOF_RC" -eq 1 && -z "$LSOF_OUT" ]]; then
  echo "No HTTP controller listening on 9090/9097"
else
  echo "lsof failed (rc=${LSOF_RC}); unable to verify listening sockets: ${LSOF_OUT}" >&2
fi

# 2. 查看各策略组当前真实选中的节点
curl -q -fsS --noproxy '*' --max-time 10 --unix-socket "$SOCK" http://localhost/proxies \
  | jq '[.proxies | to_entries[] | select(.value.type == "Selector" or .value.type == "Fallback") | {group: .key, now: .value.now}]'

# 3. 导出内核中实际生效的全部规则及顺序（⚠️ 仅本地自查：输出可能包含企业内网域名，切勿直接公开发布）
curl -q -fsS --noproxy '*' --max-time 10 --unix-socket "$SOCK" http://localhost/rules \
  | jq -r '.rules[] | [.type, .payload, .proxy] | @tsv'
```

也可以直接运行本仓库的一键脚本：

```bash
./scripts/verify-proxy.sh --check-listeners --audit-socket
```

---

## 坑 8：多设备同步与改配置前的回滚习惯

不再需要手写脆弱的本地同步脚本。新版 Clash Verge Rev 已内置 **自动备份 + WebDAV 同步**：

1. **开启变更自动备份**：设置中开启“配置变更时自动备份”（对应 `verge.yaml` 的 `auto_backup_on_change: true`），每次误改都能从本地 `clash-verge-rev-backup/` 里的压缩包快速回滚。
2. **多台电脑同步（如 MacBook Pro ↔ MacBook Air）**：在「设置 → 备份与恢复」中配置 WebDAV（坚果云、群晖、Nextcloud 等均可），一键云端备份与恢复。
   - ⚠️ **WebDAV 安全提醒**：备份包包含你的真实节点、UUID、住宅代理账密、企业内网规则及扩展脚本。务必使用**HTTPS WebDAV**、开启独立的**应用专用强密码**、将网盘目录权限限定为仅本人私有，切勿分享给他人或使用公共网盘目录。
3. **改配置三步验收**：每次改完规则或节点后，按顺序确认：
   - 选组是否仍在预期节点（如 `Proxy → VPS-Reality`、`AI-Residential → US-Residential-via-VPS`）；
   - 运行 `./scripts/verify-proxy.sh` 确认返回 0 退出码；
   - 到 Clash Verge「连接」页实际发起一次 Claude / ChatGPT / 国内应用请求，肉眼确认命中规则与出站链路。
