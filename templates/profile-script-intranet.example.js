// Clash Verge Rev 单配置扩展脚本（Profile Script）：企业内网域名共存示例
//
// 适用场景：
//   在公司内网使用 Clash Verge Rev（Fake-IP + TUN）时，某些内网服务（如 GitLab / Sonar / Jira）
//   只能通过公司内网 DNS 解析且必须直连。
//   把它放到对应 Profile 的「编辑脚本（Script）」里，无需改动主模板即可生效。
//
// 安全保护：
//   在未替换占位符（<CORP_DNS_IP> 或 *.corp.example）前，脚本会自动跳过注入，
//   避免把示例占位符写入实际生效配置。

function isPlaceholder(value) {
  return (
    typeof value !== "string" ||
    value.trim() === "" ||
    value.indexOf("<") >= 0 ||
    value.indexOf(">") >= 0 ||
    /\.corp\.example$/i.test(value.trim())
  );
}

function main(config, profileName) {
  if (!config || typeof config !== "object" || Array.isArray(config)) {
    return config;
  }

  // 使用前请替换为真实公司内网域名与公司内网 DNS IP
  var internalHosts = ["sonar.corp.example", "git.corp.example"];
  var corpDns = ["<CORP_DNS_IP>"];

  var validHosts = internalHosts.filter(function (h) {
    return !isPlaceholder(h);
  });
  var validDns = corpDns.filter(function (d) {
    return !isPlaceholder(d);
  });

  if (validHosts.length === 0 || validDns.length === 0) {
    return config;
  }

  var rules = Array.isArray(config.rules)
    ? config.rules.filter(function (r) {
        return typeof r === "string";
      })
    : [];

  var dns =
    config.dns && typeof config.dns === "object" && !Array.isArray(config.dns)
      ? config.dns
      : (config.dns = {});
  var policy =
    dns["nameserver-policy"] &&
    typeof dns["nameserver-policy"] === "object" &&
    !Array.isArray(dns["nameserver-policy"])
      ? dns["nameserver-policy"]
      : (dns["nameserver-policy"] = {});

  // 确保直连域名遵循 nameserver-policy，不回退到公网 direct-nameserver
  dns["direct-nameserver-follow-policy"] = true;

  // 仅当配置显式声明 fake-ip-filter-mode: blacklist 时才自动追加裸域名，
  // 避免缺失字段、非字符串值、whitelist 或 rule 模式被误写入不兼容条目。
  var isExplicitBlacklist =
    typeof dns["fake-ip-filter-mode"] === "string" &&
    dns["fake-ip-filter-mode"].toLowerCase() === "blacklist";
  var fakeIpFilter = Array.isArray(dns["fake-ip-filter"])
    ? dns["fake-ip-filter"]
    : isExplicitBlacklist
      ? (dns["fake-ip-filter"] = [])
      : null;

  // 倒序前置以保持数组原顺序，并清理同域名的旧 DOMAIN 规则避免冲突
  for (var i = validHosts.length - 1; i >= 0; i--) {
    var host = validHosts[i].trim();
    var rule = "DOMAIN," + host + ",DIRECT";
    var prefix = "DOMAIN," + host + ",";

    rules = [rule].concat(
      rules.filter(function (r) {
        return r !== rule && r.indexOf(prefix) !== 0;
      })
    );

    policy[host] = validDns.slice();

    if (isExplicitBlacklist && fakeIpFilter && fakeIpFilter.indexOf(host) < 0) {
      fakeIpFilter.push(host);
    }
  }

  config.rules = rules;
  return config;
}
