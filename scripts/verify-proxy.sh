#!/usr/bin/env bash
# ==============================================================================
# VPS + 住宅 IP 分流验收脚本 (Clash Verge Rev / Mihomo)
# ==============================================================================
# 用法：
#   ./scripts/verify-proxy.sh                      # 基础验收（默认混合端口 7897）
#   ./scripts/verify-proxy.sh --check-listeners    # 同时校验 7896/7898 专用隔离入口
#   ./scripts/verify-proxy.sh --audit-socket       # 通过受信任 Unix Socket 只读核对运行态
#   MAIN_PORT=7890 EXPECTED_VPS_IP=<VPS_IP> ./scripts/verify-proxy.sh
# ==============================================================================

set -euo pipefail

MAIN_PORT="${MAIN_PORT:-7897}"
CLAUDE_PORT="${CLAUDE_PORT:-7896}"
CURSOR_PORT="${CURSOR_PORT:-7898}"
TIMEOUT="${TIMEOUT:-12}"
EXPECTED_VPS_IP="${EXPECTED_VPS_IP:-}"
EXPECTED_RESIDENTIAL_IP="${EXPECTED_RESIDENTIAL_IP:-}"
MIHOMO_SOCKET="${MIHOMO_SOCKET:-}"

CHECK_LISTENERS=0
AUDIT_SOCKET=0
FAILURES=0

for arg in "$@"; do
  case "$arg" in
    --check-listeners) CHECK_LISTENERS=1 ;;
    --audit-socket) AUDIT_SOCKET=1 ;;
    -h|--help)
      sed -n '2,10p' "$0"
      exit 0
      ;;
    *)
      echo "未知参数: $arg (支持 --check-listeners, --audit-socket)" >&2
      exit 1
      ;;
  esac
done

validate_port() {
  local name="$1" val="$2"
  # 禁止前导零（避免 Bash 算术按八进制解析）并限制长度
  if [[ ! "$val" =~ ^[1-9][0-9]{0,4}$ ]] || (( 10#$val < 1 || 10#$val > 65535 )); then
    echo "[ERROR] ${name} 必须是 1..65535 的十进制整数（不可含前导零），当前值: ${val}" >&2
    exit 2
  fi
}

validate_positive_int() {
  local name="$1" val="$2"
  if [[ ! "$val" =~ ^[1-9][0-9]{0,2}$ ]] || (( 10#$val < 1 || 10#$val > 300 )); then
    echo "[ERROR] ${name} 必须是 1..300 的正整数（不可含前导零），当前值: ${val}" >&2
    exit 2
  fi
}

is_valid_ip() {
  local ip="$1"
  [[ -n "$ip" ]] || return 1
  if command -v python3 >/dev/null 2>&1; then
    python3 - "$ip" <<'PY' >/dev/null 2>&1
import ipaddress, sys
ipaddress.ip_address(sys.argv[1])
PY
    return $?
  fi
  # 无 python3 时的严格十进制 IPv4 校验兜底（拒绝前导零）
  if [[ "$ip" =~ ^([0-9]{1,3}\.){3}[0-9]{1,3}$ ]]; then
    local IFS=. o
    for o in $ip; do
      [[ "$o" =~ ^(0|[1-9][0-9]{0,2})$ ]] || return 1
      (( 10#$o >= 0 && 10#$o <= 255 )) || return 1
    done
    return 0
  fi
  return 1
}

fail() {
  echo "  [FAIL] $*"
  FAILURES=$((FAILURES + 1))
}

verify_anthropic_auth_json() {
  local body_file="$1"
  if command -v python3 >/dev/null 2>&1; then
    python3 - "$body_file" <<'PY' >/dev/null 2>&1
import json, sys

def reject_nonstandard(token):
    raise ValueError(f"non-standard JSON constant: {token}")

with open(sys.argv[1], "r", encoding="utf-8") as f:
    raw = f.read()

data = json.loads(raw, parse_constant=reject_nonstandard)
if not isinstance(data, dict):
    raise SystemExit(1)
err = data.get("error")
if not isinstance(err, dict) or err.get("type") != "authentication_error":
    raise SystemExit(1)
PY
    return $?
  elif command -v jq >/dev/null 2>&1; then
    # 拒绝非标准常量并要求输入恰好为单个合法 JSON 对象（防止串联多个 JSON）
    if grep -Eq '(^|[^[:alnum:]_"])(NaN|-?Infinity)([^[:alnum:]_"]|$)' "$body_file"; then
      return 1
    fi
    jq -se 'length == 1 and (.[0] | type == "object" and (.error | type == "object") and .error.type == "authentication_error")' "$body_file" >/dev/null 2>&1
    return $?
  fi
  return 2
}

is_trusted_socket() {
  local sock="$1" current_uid="$2"
  # 必须存在、是 Unix Socket 且非符号链接
  [[ -S "$sock" && ! -L "$sock" ]] || return 1
  local owner_uid
  owner_uid="$(stat -f '%u' "$sock" 2>/dev/null || stat -c '%u' "$sock" 2>/dev/null || echo '')"
  [[ "$owner_uid" == "$current_uid" || "$owner_uid" == "0" ]] || return 1

  # 父目录必须存在、非符号链接、属主为当前用户或 root，且不可被其他用户写入
  local parent dir_uid dir_perm
  parent="$(dirname "$sock")"
  [[ -d "$parent" && ! -L "$parent" ]] || return 1
  dir_uid="$(stat -f '%u' "$parent" 2>/dev/null || stat -c '%u' "$parent" 2>/dev/null || echo '')"
  [[ "$dir_uid" == "$current_uid" || "$dir_uid" == "0" ]] || return 1
  dir_perm="$(stat -f '%Lp' "$parent" 2>/dev/null || stat -c '%a' "$parent" 2>/dev/null || echo '777')"
  [[ "$dir_perm" =~ ^[0-7]{3,4}$ ]] || return 1
  local other_digit="${dir_perm: -1}"
  # 拒绝 other 可写（bit 2: 2,3,6,7）
  (( (8#$other_digit & 2) == 0 )) || return 1
  return 0
}

validate_port "MAIN_PORT" "$MAIN_PORT"
validate_port "CLAUDE_PORT" "$CLAUDE_PORT"
validate_port "CURSOR_PORT" "$CURSOR_PORT"
validate_positive_int "TIMEOUT" "$TIMEOUT"

if [[ -n "$EXPECTED_VPS_IP" ]] && ! is_valid_ip "$EXPECTED_VPS_IP"; then
  echo "[ERROR] EXPECTED_VPS_IP 不是合法 IP: ${EXPECTED_VPS_IP}" >&2
  exit 2
fi
if [[ -n "$EXPECTED_RESIDENTIAL_IP" ]] && ! is_valid_ip "$EXPECTED_RESIDENTIAL_IP"; then
  echo "[ERROR] EXPECTED_RESIDENTIAL_IP 不是合法 IP: ${EXPECTED_RESIDENTIAL_IP}" >&2
  exit 2
fi

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

CURL_PROXY=(curl -q -fsS --max-time "$TIMEOUT" --noproxy '')
PROXY_URL="http://127.0.0.1:${MAIN_PORT}"

echo "==> [1/4] 检查默认代理出口（预期：VPS 固定 IP，非住宅 ISP）"
VPS_RAW=""
VPS_RC=0
VPS_RAW="$("${CURL_PROXY[@]}" -x "$PROXY_URL" https://api.ipify.org 2>/dev/null)" || VPS_RC=$?
VPS_IP="$(printf '%s' "$VPS_RAW" | tr -d '\r\n')"
if [[ "$VPS_RC" -ne 0 ]] || ! is_valid_ip "$VPS_IP"; then
  fail "无法从 ${PROXY_URL} 获取合法默认出口 IP（curl rc=${VPS_RC}, 返回值=${VPS_IP:-<empty>}）。"
  VPS_IP=""
else
  echo "  默认出口 IP : ${VPS_IP}"
  if [[ -n "$EXPECTED_VPS_IP" ]]; then
    if [[ "$VPS_IP" == "$EXPECTED_VPS_IP" ]]; then
      echo "  [PASS] 与 EXPECTED_VPS_IP 匹配。"
    else
      fail "默认出口 IP (${VPS_IP}) 与 EXPECTED_VPS_IP (${EXPECTED_VPS_IP}) 不一致。"
    fi
  fi
  if command -v jq >/dev/null 2>&1; then
    IPINFO_RC=0
    IPINFO_JSON="$("${CURL_PROXY[@]}" -x "$PROXY_URL" https://ipinfo.io/json 2>/dev/null)" || IPINFO_RC=$?
    if [[ "$IPINFO_RC" -eq 0 && -n "$IPINFO_JSON" ]]; then
      printf '%s\n' "$IPINFO_JSON" \
        | jq -r '"  归属信息    : \(.country // "?") / \(.region // "?") / \(.org // "?")"' 2>/dev/null || true
    fi
  fi
fi

echo ""
echo "==> [2/4] 检查 Claude 分流出口（预期：美国静态住宅 IP，且与默认 VPS IP 不同）"
CLAUDE_TRACE=""
CLAUDE_RC=0
CLAUDE_TRACE="$("${CURL_PROXY[@]}" -x "$PROXY_URL" https://claude.ai/cdn-cgi/trace 2>/dev/null)" || CLAUDE_RC=$?
CLAUDE_IP="$(printf '%s\n' "$CLAUDE_TRACE" | awk -F= '$1 == "ip" { print $2; exit }' | tr -d '\r\n')"
if [[ "$CLAUDE_RC" -ne 0 ]] || ! is_valid_ip "$CLAUDE_IP"; then
  fail "无法从 claude.ai/cdn-cgi/trace 获取合法 IP（curl rc=${CLAUDE_RC}, 返回值=${CLAUDE_IP:-<empty>}）。"
  CLAUDE_IP=""
else
  echo "  Claude 出口 : ${CLAUDE_IP}"
  if ! is_valid_ip "$VPS_IP"; then
    echo "  [WARN] 默认出口 IP 未获取成功，暂无法验证双出口是否分离。"
  elif [[ "$CLAUDE_IP" == "$VPS_IP" ]]; then
    fail "Claude 出口 IP 与默认 VPS IP 相同！请检查 rules 顺序与 AI-Residential 选组。"
  else
    echo "  [PASS] 出口分离正常（Claude 出口与默认出口不同）。"
  fi
  if [[ -n "$EXPECTED_RESIDENTIAL_IP" ]]; then
    if [[ "$CLAUDE_IP" == "$EXPECTED_RESIDENTIAL_IP" ]]; then
      echo "  [PASS] 与 EXPECTED_RESIDENTIAL_IP 匹配。"
    else
      fail "Claude 出口 IP (${CLAUDE_IP}) 与 EXPECTED_RESIDENTIAL_IP (${EXPECTED_RESIDENTIAL_IP}) 不一致。"
    fi
  fi
fi

echo ""
echo "==> [3/4] 检查 Anthropic API 鉴权层穿透（预期：HTTP 401 + 合法 JSON .error.type == authentication_error）"
API_HDR="${TMP_DIR}/api.hdr"
API_BODY="${TMP_DIR}/api.body"
API_CODE=""
API_CURL_RC=0
API_CODE="$(curl -q -sS --max-time "$TIMEOUT" --noproxy '' -x "$PROXY_URL" \
  -H 'anthropic-version: 2023-06-01' \
  -D "$API_HDR" -o "$API_BODY" -w '%{http_code}' \
  https://api.anthropic.com/v1/models 2>/dev/null)" || API_CURL_RC=$?

if [[ "$API_CURL_RC" -ne 0 ]]; then
  fail "请求 api.anthropic.com 失败（curl 退出码 ${API_CURL_RC}）。"
elif [[ "$API_CODE" != "401" ]]; then
  fail "api.anthropic.com 返回非预期状态码 HTTP ${API_CODE:-unknown}（预期 401）。"
elif ! grep -qi '^content-type:.*application/json' "$API_HDR"; then
  fail "api.anthropic.com 返回 HTTP 401 但 Content-Type 非 application/json（可能被中间代理拦截）。"
else
  JSON_RC=0
  verify_anthropic_auth_json "$API_BODY" || JSON_RC=$?
  if [[ "$JSON_RC" -eq 0 ]]; then
    echo "  [PASS] api.anthropic.com 返回 HTTP 401 及合法 JSON (error.type=authentication_error)。"
  elif [[ "$JSON_RC" -eq 2 ]]; then
    fail "缺少 jq 或 python3，无法严格校验 api.anthropic.com 返回的 JSON 结构。"
  else
    fail "api.anthropic.com 返回体不是合法的 Anthropic authentication_error JSON。"
  fi
fi
echo "  提示：用 curl 直接请求 https://claude.ai/ 首页遇到 403 通常是 curl 的 TLS 指纹触发挑战，请以真实浏览器为准。"

echo ""
echo "==> [4/4] 检查高频站点连通性与延迟"
for url in https://chatgpt.com https://gemini.google.com https://cursor.com https://github.com https://registry.npmjs.org; do
  SITE_OUT=""
  SITE_RC=0
  SITE_OUT="$(curl -q -sS --max-time "$TIMEOUT" --noproxy '' -x "$PROXY_URL" \
    -o /dev/null -w '%{http_code} %{time_starttransfer}' "$url" 2>/dev/null)" || SITE_RC=$?
  if [[ "$SITE_RC" -ne 0 ]]; then
    fail "${url} 请求失败（curl 退出码 ${SITE_RC}）"
  else
    HTTP_CODE="${SITE_OUT%% *}"
    TTFB="${SITE_OUT#* }"
    case "$HTTP_CODE" in
      2[0-9][0-9]|3[0-9][0-9])
        printf "  [PASS] %-28s -> HTTP %s  ttfb=%ss\n" "$url" "$HTTP_CODE" "$TTFB"
        ;;
      403)
        printf "  [WARN] %-28s -> HTTP 403  ttfb=%ss（可能是 curl TLS 指纹触发反爬挑战，请用浏览器确认）\n" "$url" "$TTFB"
        ;;
      *)
        fail "${url} 返回异常状态码 HTTP ${HTTP_CODE} (ttfb=${TTFB}s)"
        ;;
    esac
  fi
done

if [[ "$CHECK_LISTENERS" -eq 1 ]]; then
  echo ""
  echo "==> [可选] 检查专用隔离入口（预期：与 Claude 住宅出口 IP 一致）"
  for port in "$CLAUDE_PORT" "$CURSOR_PORT"; do
    PORT_RAW=""
    PORT_RC=0
    PORT_RAW="$("${CURL_PROXY[@]}" -x "http://127.0.0.1:${port}" https://api.ipify.org 2>/dev/null)" || PORT_RC=$?
    PORT_IP="$(printf '%s' "$PORT_RAW" | tr -d '\r\n')"
    if [[ "$PORT_RC" -ne 0 ]] || ! is_valid_ip "$PORT_IP"; then
      fail "127.0.0.1:${port} 请求失败或未返回合法 IP（curl rc=${PORT_RC}, 返回值=${PORT_IP:-<empty>}）"
    elif is_valid_ip "$CLAUDE_IP" && [[ "$PORT_IP" == "$CLAUDE_IP" ]]; then
      echo "  [PASS] 127.0.0.1:${port} -> ${PORT_IP} (与住宅出口一致)"
    else
      fail "127.0.0.1:${port} -> ${PORT_IP} (与 Claude 出口 ${CLAUDE_IP:-<unknown>} 不一致)"
    fi
  done
fi

if [[ "$AUDIT_SOCKET" -eq 1 ]]; then
  echo ""
  echo "==> [可选] 通过受信任本机 Unix Socket 只读核对 Mihomo 运行态"
  CURRENT_UID="$(id -u)"
  DEFAULT_SOCK="/var/run/clash-verge-service/users/${CURRENT_UID}/verge-mihomo.sock"
  SOCK_CANDIDATE="${MIHOMO_SOCKET:-$DEFAULT_SOCK}"

  if ! is_trusted_socket "$SOCK_CANDIDATE" "$CURRENT_UID"; then
    fail "未找到受信任的 Unix Socket（${SOCK_CANDIDATE} 不存在、为符号链接、或属主/父目录权限不可信）。"
  elif ! command -v jq >/dev/null 2>&1; then
    fail "未安装 jq，无法格式化审计 Socket：${SOCK_CANDIDATE}"
  else
    echo "  Socket: ${SOCK_CANDIDATE}"
    SOCK_CURL=(curl -q -fsS --noproxy '*' --max-time "$TIMEOUT" --unix-socket "$SOCK_CANDIDATE")
    CFG_RC=0; CFG_JSON="$("${SOCK_CURL[@]}" http://localhost/configs 2>/dev/null)" || CFG_RC=$?
    PRX_RC=0; PRX_JSON="$("${SOCK_CURL[@]}" http://localhost/proxies 2>/dev/null)" || PRX_RC=$?
    RUL_RC=0; RUL_JSON="$("${SOCK_CURL[@]}" http://localhost/rules 2>/dev/null)" || RUL_RC=$?

    if [[ "$CFG_RC" -ne 0 || "$PRX_RC" -ne 0 || "$RUL_RC" -ne 0 || -z "$CFG_JSON" || -z "$PRX_JSON" || -z "$RUL_JSON" ]]; then
      fail "通过 Unix Socket 读取 Mihomo 运行态失败（rc=${CFG_RC}/${PRX_RC}/${RUL_RC}）。"
    else
      printf '%s\n' "$CFG_JSON" \
        | jq '{mode, "mixed-port", "allow-lan", ipv6, tun: {enable: .tun.enable, stack: .tun.stack}}' \
        || fail "解析 /configs JSON 失败"
      printf '%s\n' "$PRX_JSON" \
        | jq '[.proxies | to_entries[] | select(.value.type == "Selector" or .value.type == "Fallback" or .value.type == "URLTest") | {group: .key, type: .value.type, now: .value.now}]' \
        || fail "解析 /proxies JSON 失败"
      RULE_COUNT="$(printf '%s\n' "$RUL_JSON" | jq -e '.rules | length' 2>/dev/null || true)"
      if [[ "$RULE_COUNT" =~ ^[0-9]+$ ]]; then
        echo "  当前生效规则数: ${RULE_COUNT}"
      else
        fail "解析 /rules JSON 失败"
      fi
      echo "  提示：如需核实 HTTP 外部控制端口未对外监听，请用 lsof / ss 检查实际监听套接字。"
    fi
  fi
fi

echo ""
if [[ "$FAILURES" -gt 0 ]]; then
  echo "验收未通过：共发现 ${FAILURES} 项异常，请按上方提示排查。" >&2
  exit 1
fi
echo "验收全部通过（0 项异常）。"
