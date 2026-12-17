// Clash Verge Rev 全局扩展脚本（Global Script）安全示例
//
// 常见踩坑：
//   如果直接无脑前置 "DOMAIN,gemini.google.com,Proxy"，
//   当你临时切换到一份没有 "Proxy" 策略组的其他订阅时，内核校验会直接报错启动失败！
//
// 正确做法：对输入配置做完整类型校验，确认目标策略组或节点存在后再注入并去重。

function main(config, profileName) {
  if (!config || typeof config !== "object" || Array.isArray(config)) {
    return config;
  }

  var targetGroup = "Proxy"; // 若你的主策略组叫其他名字，改为对应名称
  var rule = "DOMAIN,gemini.google.com," + targetGroup;

  var rawGroups = Array.isArray(config["proxy-groups"])
    ? config["proxy-groups"]
    : [];
  var rawProxies = Array.isArray(config.proxies) ? config.proxies : [];

  var groups = rawGroups
    .filter(function (g) {
      return (
        g && typeof g === "object" && !Array.isArray(g) && typeof g.name === "string"
      );
    })
    .map(function (g) {
      return g.name;
    });

  var proxies = rawProxies
    .filter(function (p) {
      return (
        p && typeof p === "object" && !Array.isArray(p) && typeof p.name === "string"
      );
    })
    .map(function (p) {
      return p.name;
    });

  var exists =
    groups.indexOf(targetGroup) >= 0 || proxies.indexOf(targetGroup) >= 0;

  if (exists) {
    var existingRules = Array.isArray(config.rules) ? config.rules : [];
    var filtered = existingRules.filter(function (r) {
      return typeof r === "string" && r !== rule;
    });
    config.rules = [rule].concat(filtered);
  }

  return config;
}
