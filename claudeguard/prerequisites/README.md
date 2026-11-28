# Claude 代理保护的 JFFS 基础配置

安装包要求路由器已经配置以下组件。

| 仓库文件 | 路由器目标 |
| --- | --- |
| `claude-proxy-guard` | `/jffs/scripts/claude-proxy-guard`（权限 `755`） |
| `claude-proxy-only.conf` | `/jffs/configs/claude-proxy-only.conf` |

1. 确认已启用 JFFS 自定义脚本和配置。在 `/jffs/configs/dnsmasq.conf.add` 中加入 `conf-file=/jffs/configs/claude-proxy-only.conf`，保留已有内容。此配置将 Claude 相关域名交给 MerlinClash 的本地 DNS 端口 `23453`。按路由器的正常管理流程重新加载 DNS 设置使它生效。
2. 在 `/jffs/scripts/firewall-start` 中接入 `/jffs/scripts/claude-proxy-guard apply`，然后手动执行该命令并运行 `/jffs/scripts/claude-proxy-guard status` 确认规则已安装。
3. 软件中心离线安装包只会自动接管与 [原始启动脚本](../claudeguard/guard-original.sh) 或 [已安装版本的启动脚本](../claudeguard/guard-hook.sh) 完全相同的 `firewall-start`。已有其他自定义逻辑时，安装程序会提示并停止，避免覆盖现有逻辑。

防火墙规则覆盖 [Anthropic 公布的 IPv4 和 IPv6 入口网段](https://platform.claude.com/docs/en/api/ip-addresses)，另保留局域网对 Clash Fake-IP 网段的转发拦截。其他网段上的第三方云入口不在这条规则的覆盖范围内。卸载软件中心插件后，JFFS 基础防火墙和 DNS 保护仍按原有配置运行。
