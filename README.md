# 路由器插件

适用于带 Koolshare 软件中心的华硕路由器。本仓库收录两款插件的源码和离线安装包，当前以 RT-AX86U 上使用的 HND 软件中心为准。

| 插件 | 版本 | 功能 | 离线安装包 |
| --- | --- | --- | --- |
| Claude 代理保护 | 1.0.3 | 阻止 Claude 官方入口直连，查看代理连接和 DNS 查询 | [claudeguard.tar.gz](claudeguard/claudeguard.tar.gz?raw=true) |
| 网络守护 | 1.0.0 | 监控外网与 DNS，可在持续故障时自动重启路由器 | [netwatchdog.tar.gz](netwatchdog/netwatchdog.tar.gz?raw=true) |

## 安装

在路由器「软件中心 → 离线安装」上传对应的 `.tar.gz`。安装成功后，从「已安装」打开插件。

### Claude 代理保护

此安装包沿用现有部署方式，接入路由器上已经安装的 JFFS 防火墙和 DNS 保护。已经部署保护的路由器可以用安装包更新插件页面和查询日志组件。新路由器需先完成 [JFFS 基础配置](claudeguard/prerequisites/README.md)。

「当前代理连接」使用 MerlinClash 控制器读取数据，当前支持控制器监听在路由器的 LAN 地址、端口为 `9990` 的部署。「最近 DNS 查询」表示设备查询过相应域名。直连拒绝由 JFFS 防火墙执行，插件页面目前没有逐条显示被拒绝的连接。

### 网络守护

全新安装时，监控与自动重启默认关闭。从插件页面启用监控后，每分钟检测一次外网连通性和路由器 DNS。自动重启可独立选择。覆盖安装保留已有配置、日志和重启冷却记录。

## 目录和打包

每款插件单独存放。外层目录包含 `config.json.js`、`version` 和安装包。内层同名目录是离线安装包源码，包含 `install.sh`、平台标记和软件中心页面。

使用 Python 3.9 或更新版本打包，无需安装第三方依赖。

```bash
python3 build.py
python3 build.py netwatchdog
python3 build.py --check
```

打包时同步生成安装包的 MD5 和版本文件。目录格式参考 [Koolshare 的 rogsoft](https://github.com/koolshare/rogsoft)。
