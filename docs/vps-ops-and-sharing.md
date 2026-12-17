# VPS 长效运维、协议升级与小团队合租方案

当这套方案稳定运行几个月后，你大概率会遇到三类进阶需求：
1. 晚高峰丢包或某个协议被干扰，想做**内核调优 + 多协议兜底**；
2. 手机端（Android / iOS）想**复用同一台 VPS 和同一套分流思路**；
3. 买了年付 $169/年、月流量 1–2 TB 的优化线路 VPS，想跟 **1–2 位朋友或同事合租分摊成本**，又不想交出 S-UI 管理员密码、也不想有人跑爆全机流量。

本文汇总经过长期运行验证的 VPS 侧工程实践（所有配置均已脱敏为通用模板）。

---

## 一、VPS 内核网络调优（BBR + fq + 缓冲区）

很多 VPS 默认内核没开 BBR 或 UDP/TCP 缓冲区偏小，跑 VLESS-Reality 和 Hysteria2 时晚高峰速率上不去。

在 VPS 上写入 `/etc/sysctl.d/99-proxy-tuning.conf`：

```ini
net.core.default_qdisc = fq
net.core.tcp_congestion_control = bbr
net.core.rmem_max = 16777216
net.core.wmem_max = 16777216
net.ipv4.tcp_fastopen = 3
```

加载并验证：

```bash
sysctl --system
sysctl net.core.tcp_congestion_control net.core.default_qdisc
```

看到输出 `bbr` 和 `fq` 说明系统参数已写入内核（需内核已启用 `tcp_bbr` 模块，且主要对**后续新建连接**生效；如旧内核不支持可先检查 `modprobe tcp_bbr`）。

---

## 二、多协议兜底与被墙应急思路

### 1. 推荐协议组合

| 层级 | 协议 | 传输层 | 定位与特点 |
|---|---|---|---|
| **主线** | **VLESS + XTLS-Vision + Reality** | TCP 443 | 零证书依赖、抗主动探测强、日常延迟与兼容性较好 |
| **晚高峰抗丢包备线** | **Hysteria2**（或 **TUIC**） | UDP (QUIC) | 晚高峰高丢包时吞吐通常优于 TCP；建议配正规证书并保持 `skip-cert-verify: false`，开启 `masquerade` 伪装普通站点避免主动探测 |
| **极端兜底（可选）** | **VLESS + WebSocket + TLS 经 Cloudflare CDN** | TCP 443 (CDN) | 当 VPS 的 IPv4 被彻底封锁时，靠 Cloudflare 回源应急续命（延迟会升到 ~1.5–2s，仅作兜底） |

客户端（Mihomo / Clash Verge Rev / FlClash）用 `fallback` 策略组串联即可在健康检查周期内自动切换（切换前仍会有短暂检测延迟，且**切勿给备线长期开 `skip-cert-verify: true`**）：

```yaml
proxy-groups:
  - name: VPS-Fallback
    type: fallback
    proxies:
      - VPS-Reality
      - VPS-Hy2
      - CF-Fallback # 可选：Cloudflare 应急备线
    url: https://www.gstatic.com/generate_204
    interval: 180
```

> ⚠️ **住宅链路的故障域说明**：如果你的 `US-Residential-via-VPS` 节点里写的是 `dialer-proxy: VPS-Reality`，那么当 `VPS-Reality` 主线故障时，`Proxy` 组的 `VPS-Fallback` **不会自动恢复住宅链路**。希望住宅链路也具备自动容灾时，可在确保所有备线均已正确开启证书校验（`skip-cert-verify: false`）的前提下，将 `dialer-proxy` 指向 `VPS-Fallback`（详见 [templates/clash-verge-advanced.example.yaml](../templates/clash-verge-advanced.example.yaml)）。

### 2. 判断“端口挂了”还是“IP 被墙了”

当客户端突然连不上 VPS 时，按顺序排查：

1. **先排除服务商与进程本身问题**：通过服务商后台 VNC / 控制台检查 VPS 是否在线、服务商是否有网络维护公告，以及 `sing-box` / `s-ui` / 防火墙是否正常放行并监听端口。
2. **对比海内外连通性**：若海外机器或面板 VNC 确认端口正常监听且防火墙放行，但国内多运营商对新开 TCP 和 UDP 端口均完全超时，高度怀疑 **IPv4 被封**。
3. **应急处理顺序**：
   - 若 VPS 有公网 IPv6（`ip -6 addr` 查看），手机 5G 等支持 IPv6 的网络可临时测试 IPv6 直连；
   - 通过可选的 Cloudflare CDN 备线临时续命；
   - 在 VPS 面板（如搬瓦工 KiwiVM）更换干净 IP 或迁移机房，替换客户端 YAML 中的 `server` 字段并重新跑验收脚本。

### 3. 手机端复用

Android 端可使用基于 Mihomo 内核的客户端（如 FlClash / Clash Meta for Android），导入精简版 YAML 结构（移除手机端不需要的本机 `listeners` 端口，并在移动网络下按需验证 IPv6 行为）。

---

## 三、2–3 人合租一台 VPS 的透明运维架构

S-UI 面板默认只有**单一管理员账号**，把管理员密码直接分给合租伙伴存在明显风险（容易误删入站、看到他人凭据、或无意暴露面板）。

成熟的多人共享方案核心是四个字：**隔离 + 透明**。

### 整体架构

```text
                        ┌─ SNI = dashboard.example.com (或 <ip-dashed>.sslip.io)
                        │   └─► Caddy (bind 127.0.0.1:8443，Let's Encrypt 证书 + Basic Auth)
                        │        └─► 只读静态流量看板 + 只读 JSON（严格字段白名单）
TCP 443 ─► HAProxy ─────┤
          (按 SNI 分流)  │
                        └─ 其他 SNI（VLESS-Reality 伪装域名）
                            └─► sing-box (127.0.0.1:10443，客户端仍连 443，配置零改动)

UDP 443 ──────────────────────► sing-box (TUIC / Hysteria2 直接监听)

systemd timers (本机定时任务)：
  ├── 每月账单日 00:05 ──► sui-quota-reset.sh    （flock 互斥锁 + SQLite 事务内幂等清零）
  ├── 每 2 分钟       ──► dashboard-collect.py   （白名单字段采集 + 原子替换静态 JSON）
  └── 每 5 分钟       ──► traffic-alert.py       （单人突增 / 余额不足 / 服务停机告警）
```

### 组件 1：443 端口 HAProxy SNI 分流（安全暴露只读看板）

如果把只读看板放在 `8443` 自签证书端口，浏览器会有安全警告，且部分云端出口只放行 `443`。用 **HAProxy** 在 TCP 层按 TLS SNI 分流，就能让 **VLESS-Reality** 和 **正规 HTTPS 看板**共享 `443` 端口，客户端配置无需改动：

1. **先做一致性 SQLite 备份（不要直接 `cp` 在线 WAL 数据库！）**：
   ```bash
   # 方式 A（推荐）：SQLite 官方在线一致备份 API，安全包含 WAL 已提交数据
   sqlite3 /usr/local/s-ui/db/s-ui.db ".backup '/root/s-ui.db.bak-presni'"

   # 方式 B：先停服再拷贝主库（确认无残留 WAL 后再启动）
   # systemctl stop s-ui && cp /usr/local/s-ui/db/s-ui.db /root/s-ui.db.bak-presni && systemctl start s-ui
   ```
2. **先写配置并做语法预检，再切换端口**：
   - 写 `/etc/haproxy/haproxy.cfg`（务必配置合理超时，避免空闲连接堆积或过早断流）：
     ```haproxy
     defaults
         mode tcp
         timeout connect 5s
         timeout client  120s
         timeout server  120s

     frontend https_in
         bind *:443
         mode tcp
         tcp-request inspect-delay 5s
         tcp-request content accept if { req_ssl_hello_type 1 }

         acl is_dashboard req_ssl_sni -i dashboard.example.com
         use_backend bk_caddy if is_dashboard
         default_backend bk_reality

     backend bk_caddy
         mode tcp
         server caddy 127.0.0.1:8443

     backend bk_reality
         mode tcp
         server singbox 127.0.0.1:10443
     ```
   - 预检 HAProxy 配置：
     ```bash
     haproxy -c -f /etc/haproxy/haproxy.cfg
     ```
3. **配置 Caddy 仅绑定回环 `127.0.0.1:8443` + Basic Auth**：
   ```caddyfile
   https://dashboard.example.com:8443 {
       bind 127.0.0.1
       basic_auth {
           user_a <CADDY_BCRYPT_HASH_A>
           user_b <CADDY_BCRYPT_HASH_B>
       }
       root * /var/www/sui-dashboard
       file_server
   }
   ```
   - `caddy validate --config /etc/caddy/Caddyfile` 校验无误后，再将 S-UI 中的 VLESS-Reality 监听改为 `127.0.0.1:10443`，并依次启动 `caddy`、`haproxy`、验证 `443` 流量与看板登录（若用 Let's Encrypt HTTP-01 续期，需单独放行 TCP 80 给 Caddy 监听）。
4. **只读 JSON 的最小暴露与原子写入原则**：
   - 采集脚本只能从 S-UI 本地 API 读取并**按白名单字段**写出 `generated_at`、`plan`、`users[].{name, used_bytes, limit_bytes, remaining_bytes, enabled}`，**严禁原样转存节点配置、UUID、密钥或入站详情**；
   - 采集脚本使用的 S-UI 凭据放独立文件（`root:root 600`），与 `/var/www/sui-dashboard` 目录隔离；
   - 更新静态 `usage.json` 时先写同目录临时文件再 `os.replace()` 原子替换，防止并发读到半截 JSON。

### 组件 2：按月账单日自动重置每人配额（`systemd timer` + `.service` + 事务幂等）

在 S-UI 中为每位合租人创建唯一命名的独立客户端（如 `user_a`、`user_b`），并将月总流量均分（服务商按十进制 `1 GB = 10^9 bytes` 计费）。

#### 1) 定时器和对应 Service 单元

`/etc/systemd/system/sui-quota-reset.service`：

```ini
[Unit]
Description=Reset monthly S-UI client traffic quotas
After=network.target s-ui.service

[Service]
Type=oneshot
User=root
Group=root
ExecStart=/usr/local/sbin/sui-quota-reset.sh
```

`/etc/systemd/system/sui-quota-reset.timer`：

```ini
[Unit]
Description=Monthly S-UI quota reset on billing day

[Timer]
# 假设每月 16 日刷新流量周期，按需修改日期与时区
OnCalendar=*-*-16 00:05:00 Asia/Shanghai
Persistent=true
Unit=sui-quota-reset.service

[Install]
WantedBy=timers.target
```

启用与验证：

```bash
chmod 700 /usr/local/sbin/sui-quota-reset.sh
systemctl daemon-reload
systemctl enable --now sui-quota-reset.timer
systemctl list-timers --all | grep sui-quota-reset
```

#### 2) 加固版配额重置脚本（`/usr/local/sbin/sui-quota-reset.sh`）

设计要点：
- **真正互斥锁**：`flock -n` 防止定时与手动并发重复执行；
- **按最近账单日计算周期 ID**：避免跨月关机后 `Persistent=true` 补跑误跳过真实账单日；
- **严格启停状态管理**：记录 `s-ui` 原始状态，停服失败立即中止而不写库，结束仅当原本运行时才重启并验证健康；
- **事务内原子幂等 + 唯一性校验 + 默认保留停用状态**：
  - 使用 SQLite `mode=rw` 打开已有库（路径写错不会静默建空库）；
  - 校验每个目标名称**恰好命中 1 条唯一记录**（防止重名或漏匹配）；
  - 把 `quota_reset_log` 周期记录与 `UPDATE clients` 放进**同一事务**；
  - **默认不自动重新启用任何 `enable = 0` 的账号**：仅凭“已用流量 ≥ 配额”无法区分是配额耗尽、账号到期还是管理员因安全事件手动封禁。重置脚本只清零流量并更新上限，遇到 `enable = 0` 的账号会打印告警提醒管理员核对到期日与停用原因后再人工恢复（若需自动恢复，必须另行维护可信的停用原因字段并同时校验未到期）。

```bash
#!/usr/bin/env bash
set -euo pipefail

DB="/usr/local/s-ui/db/s-ui.db"
QUOTA_BYTES=1000000000000          # 1000 GB (10^12 bytes)
BILLING_DAY=16                     # 账单日（1..28）
TZ_NAME="Asia/Shanghai"
CLIENTS=("user_a" "user_b")        # 替换为你的 S-UI 唯一客户端名称
LOCK_FILE="/run/sui-quota-reset.lock"

exec 9>"$LOCK_FILE"
if ! flock -n 9; then
  echo "Another quota reset is already running; exiting." >&2
  exit 0
fi

# 计算「最近一次账单日」作为周期标识 (YYYY-MM-DD)，避免跨月补跑误跳过
CYCLE="$(python3 - "$BILLING_DAY" "$TZ_NAME" <<'PY'
import datetime, sys
from zoneinfo import ZoneInfo

day = int(sys.argv[1])
now = datetime.datetime.now(ZoneInfo(sys.argv[2])).date()
if now.day >= day:
    cycle_date = now.replace(day=day)
else:
    prev_month_last = now.replace(day=1) - datetime.timedelta(days=1)
    cycle_date = prev_month_last.replace(day=min(day, prev_month_last.day))
print(cycle_date.isoformat())
PY
)"

WAS_ACTIVE=0
if systemctl is-active --quiet s-ui; then
  WAS_ACTIVE=1
fi

restore_service() {
  if [[ "$WAS_ACTIVE" -eq 1 ]]; then
    systemctl start s-ui
    systemctl is-active --quiet s-ui
  fi
}

if [[ "$WAS_ACTIVE" -eq 1 ]]; then
  systemctl stop s-ui
  if systemctl is-active --quiet s-ui; then
    echo "Failed to stop s-ui cleanly; aborting DB update." >&2
    exit 1
  fi
fi
trap restore_service EXIT

python3 - "$DB" "$QUOTA_BYTES" "$CYCLE" "${CLIENTS[@]}" <<'PY'
import datetime, sqlite3, sys

db, quota, cycle, names = sys.argv[1], int(sys.argv[2]), sys.argv[3], sys.argv[4:]
if len(names) != len(set(names)):
    raise SystemExit("duplicate client names in CLIENTS config")

con = sqlite3.connect(f"file:{db}?mode=rw", uri=True, timeout=30)
try:
    con.execute("BEGIN IMMEDIATE")
    con.execute(
        """
        CREATE TABLE IF NOT EXISTS quota_reset_log (
            cycle TEXT PRIMARY KEY,
            reset_at TEXT NOT NULL
        )
        """
    )
    if con.execute("SELECT 1 FROM quota_reset_log WHERE cycle = ?", (cycle,)).fetchone():
        con.rollback()
        print(f"Cycle {cycle} already reset in DB; skipping.")
        sys.exit(0)

    cols = {row[1] for row in con.execute("PRAGMA table_info(clients)").fetchall()}
    required = {"id", "name", "up", "down", "volume", "enable"}
    if not required.issubset(cols):
        raise SystemExit(f"unexpected clients schema: missing {required - cols}")

    placeholders = ",".join("?" for _ in names)
    rows = con.execute(
        f"SELECT id, name, up, down, volume, enable FROM clients WHERE name IN ({placeholders})",
        names,
    ).fetchall()

    by_name = {}
    for row in rows:
        by_name.setdefault(row[1], []).append(row)

    for target in names:
        matched = by_name.get(target, [])
        if len(matched) != 1:
            raise SystemExit(f"client {target!r} expected 1 unique row, found {len(matched)}")

    for target in names:
        cid, name, up, down, volume, enable = by_name[target][0]
        # 默认保留原有 enable 状态，绝不自动解封已停用账号（防止误恢复手动封禁或已到期账号）
        con.execute(
            "UPDATE clients SET up = 0, down = 0, volume = ? WHERE id = ?",
            (quota, cid),
        )
        if enable == 0:
            print(
                f"reset {name} (id={cid}): used=0, limit={quota}, "
                f"WARNING: account remains disabled (enable=0); verify expiry/reason before re-enabling manually"
            )
        else:
            print(f"reset {name} (id={cid}): used=0, limit={quota}, enable={enable} (unchanged)")

    now_iso = datetime.datetime.now(datetime.timezone.utc).isoformat()
    con.execute(
        "INSERT INTO quota_reset_log (cycle, reset_at) VALUES (?, ?)",
        (cycle, now_iso),
    )
    con.commit()
finally:
    con.close()
PY

restore_service
trap - EXIT
echo "Quota reset complete and s-ui verified."
```

### 组件 3：纯规则流量异常告警（不依赖本机在线）

合租最怕某台设备中招、Docker/云盘备份误走代理，一夜跑光整月流量。建议在 VPS 本机挂一个每 5 分钟执行一次的轻量告警脚本（`systemd timer`），通过 Webhook（飞书 / 企业微信 / Telegram / 邮件）推送：

- **瞬时突增告警**：单人近 1 小时 ≥ 5 GB（冷却 3 小时不重复报）
- **日耗告警**：单人近 24 小时 ≥ 50 GB（冷却 12 小时不重复报）
- **余额水位告警**：单人剩余 < 100 GB / < 20 GB，整机套餐剩余 < 200 GB / < 50 GB（每周期每档仅报一次）
- **可用性告警**：账号被停用、代理核心进程停止、或连续 3 次采样失败

### 安全与回滚红线

1. **凭证隔离**：Webhook URL、API Token、SMTP 密码一律放独立 root 只读文件（`chmod 600`），**不要写死在脚本里，也不要贴进公开聊天记录或 Git 仓库**。
2. **加固的只读 SSH 查询别名**：如果习惯用本机脚本查询流量，不要用普通 root Key；在服务端 `authorized_keys` 中显式加上 `restrict` 禁用所有转发，并绑定固定白名单封装脚本：
   ```text
   restrict,command="/usr/local/libexec/sui-query" ssh-ed25519 AAAA... readonly-query
   ```
   同时在 `/etc/ssh/sshd_config` 的对应 `Match User` 块中配置 `DisableForwarding yes`、`PermitTTY no`，且 `/usr/local/libexec/sui-query` 内部只接受固定只读子命令白名单（如 `status`、`clients`、`traffic`），拒绝任意参数拼接与 shell 展开。
3. **一致性回滚路径**：启用 HAProxy 改端口前务必按上文方式留好 `s-ui.db.bak-presni` 一致性备份。回滚时启用 `set -euo pipefail`，先校验备份文件非空、包含完整 `clients` 表结构且通过 `PRAGMA integrity_check`，严格确认 `ActiveState=inactive`，用独立随机目录归档当前库与 WAL 附属文件，再覆盖恢复并精确校验 `443` 端口监听：
   ```bash
   set -euo pipefail
   BACKUP="/root/s-ui.db.bak-presni"
   DB="/usr/local/s-ui/db/s-ui.db"

   # 1. 核验备份文件非空、通过 SQLite 完整性检查，且包含预期表结构与记录（避免空库误判通过）
   test -s "$BACKUP"
   python3 - "$BACKUP" <<'PY'
import sqlite3, sys
con = sqlite3.connect(f"file:{sys.argv[1]}?mode=ro", uri=True)
try:
    ic = con.execute("PRAGMA integrity_check;").fetchall()
    if ic != [("ok",)]:
        raise SystemExit(f"integrity_check failed: {ic}")
    cols = {r[1] for r in con.execute("PRAGMA table_info(clients);").fetchall()}
    required = {"id", "name", "up", "down", "volume", "enable"}
    if not required.issubset(cols):
        raise SystemExit(f"backup missing clients schema: {required - cols}")
    if con.execute("SELECT COUNT(*) FROM clients;").fetchone()[0] < 1:
        raise SystemExit("backup clients table is empty")
finally:
    con.close()
PY

   # 2. 停用 HAProxy 与 s-ui，并显式核对 ActiveState == inactive（防止 systemctl 异常被误判为已停服）
   systemctl disable --now haproxy
   systemctl stop s-ui
   SUI_STATE="$(systemctl show -p ActiveState --value s-ui)"
   if [[ "$SUI_STATE" != "inactive" ]]; then
     echo "s-ui ActiveState is '${SUI_STATE}' (expected 'inactive'); aborting restore!" >&2
     exit 1
   fi

   # 3. 使用独立安全临时目录归档当前数据库及 WAL/SHM 附属文件（避免目录名冲突且不直接删除）
   ARCHIVE_DIR="$(mktemp -d /root/s-ui-pre-rollback-XXXXXX)"
   chmod 700 "$ARCHIVE_DIR"
   for f in "$DB" "${DB}-wal" "${DB}-shm"; do
     [[ -e "$f" ]] && mv "$f" "$ARCHIVE_DIR/"
   done

   # 4. 恢复一致性备份（保持属主/权限）并精确验证 s-ui 与 443 端口监听（不误匹配 4430 等端口）
   cp --preserve=mode,ownership "$BACKUP" "$DB"
   systemctl start s-ui
   test "$(systemctl show -p ActiveState --value s-ui)" = "active"
   ss -lntp '( sport = :443 )' | grep -Eq 'sing-box|s-ui'
   ```
