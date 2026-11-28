#!/bin/sh
set -eu
root=$(cd "$(dirname "$0")" && pwd)
base=/jffs/addons/claudeguard
hook=/jffs/scripts/firewall-start
dbus=/usr/bin/dbus
umask 077
/jffs/scripts/claude-proxy-guard status >/dev/null
if ! cmp -s "$hook" "$root/guard-original.sh" && ! cmp -s "$hook" "$root/guard-hook.sh"; then
  printf '%s\n' '防火墙启动脚本已被其他配置修改，无法自动接入。' >&2
  exit 1
fi
mkdir -p "$base"
if [ ! -s "$base/ui-token" ]; then
  /bin/busybox hexdump -n 32 -v -e '1/1 "%02x"' /dev/urandom > "$base/ui-token"
fi
token=$(cat "$base/ui-token")
if ! printf '%s\n' "$token" | grep -Eq '^[a-f0-9]{64}$'; then exit 1; fi
sed "s/__CLAUDEGUARD_UI_KEY__/$token/" "$root/webs/Module_claudeguard.asp" > "$base/Module_claudeguard.asp"
sh -n "$root/scripts/claudeguard_audit.sh"
sh -n "$root/scripts/claudeguard_status.sh"
if ! sh "$root/scripts/claudeguard_audit.sh" apply; then
  sh "$root/scripts/claudeguard_audit.sh" remove || true
  exit 1
fi
cp "$root/scripts/claudeguard_audit.sh" "$root/scripts/claudeguard_status.sh" "$root/uninstall_claudeguard.sh" /koolshare/scripts/
chmod 755 /koolshare/scripts/claudeguard_audit.sh /koolshare/scripts/claudeguard_status.sh /koolshare/scripts/uninstall_claudeguard.sh
cp "$base/Module_claudeguard.asp" /koolshare/webs/Module_claudeguard.asp
chmod 600 /koolshare/webs/Module_claudeguard.asp
cp "$root/res/claudeguard-logs.css" "$root/res/claudeguard-logs.js" "$root/res/icon-claudeguard.png" /koolshare/res/
chmod 644 /koolshare/res/claudeguard-logs.css /koolshare/res/claudeguard-logs.js /koolshare/res/icon-claudeguard.png
cp "$root/guard-original.sh" "$root/guard-hook.sh" "$base/"
cp "$root/guard-hook.sh" "$hook.claudeguard-next"
chmod 755 "$hook.claudeguard-next"
mv "$hook.claudeguard-next" "$hook"
"$dbus" set 'softcenter_module_claudeguard_name=claudeguard'
"$dbus" set 'softcenter_module_claudeguard_title=Claude 代理保护'
"$dbus" set 'softcenter_module_claudeguard_version=1.0.3'
"$dbus" set 'softcenter_module_claudeguard_description=查看 Claude 域名查询和代理连接的来源设备'
"$dbus" set 'softcenter_module_claudeguard_home_url=Module_claudeguard.asp'
