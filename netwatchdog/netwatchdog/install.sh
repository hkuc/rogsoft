#!/bin/sh
set -eu
PATH=/koolshare/bin:/koolshare/scripts:/sbin:/bin:/usr/sbin:/usr/bin
export PATH
umask 077

root=$(cd "$(dirname "$0")" && pwd)
base=/jffs/addons/router-net-watchdog
hook=/jffs/scripts/services-start
version=$(cat "$root/version")

if [ ! -r /koolshare/scripts/base.sh ] || [ ! -x /usr/bin/flock ] || [ ! -x /usr/sbin/cru ]; then
    echo '需要带 Koolshare 软件中心和 JFFS 用户脚本支持的固件。' >&2
    exit 1
fi

install_file() {
    cp "$1" "$2.netwatchdog-next"
    chmod "$3" "$2.netwatchdog-next"
    mv -f "$2.netwatchdog-next" "$2"
}

mkdir -p "$base" /jffs/scripts
if [ ! -e "$base/config.conf" ]; then
    touch "$base/DISABLED"
    install_file "$root/runtime/default.conf" "$base/config.conf" 600
fi

install_file "$root/runtime/watchdog.sh" "$base/watchdog.sh" 700
install_file "$root/runtime/policy.sh" "$base/policy.sh" 700
install_file "$root/webs/Module_netwatchdog.asp" /koolshare/webs/Module_netwatchdog.asp 644
for asset in netwatchdog.js netwatchdog.css icon-netwatchdog.png; do
    install_file "$root/res/$asset" "/koolshare/res/$asset" 644
done
install_file "$root/scripts/netwatchdog_api.sh" /koolshare/scripts/netwatchdog_api.sh 755
install_file "$root/uninstall.sh" /koolshare/scripts/uninstall_netwatchdog.sh 755

if [ -f "$hook" ] && grep -Fxq '# BEGIN router-net-watchdog' "$hook"; then
    grep -Fxq '# END router-net-watchdog' "$hook"
else
    {
        if [ -f "$hook" ]; then cat "$hook"; else printf '%s\n' '#!/bin/sh'; fi
        printf '\n%s\n' '# BEGIN router-net-watchdog' '[ ! -x /jffs/addons/router-net-watchdog/watchdog.sh ] || /jffs/addons/router-net-watchdog/watchdog.sh start' '# END router-net-watchdog'
    } > "$hook.netwatchdog-next"
    chmod 755 "$hook.netwatchdog-next"
    mv -f "$hook.netwatchdog-next" "$hook"
fi

"$base/watchdog.sh" start
dbus set 'softcenter_module_netwatchdog_name=netwatchdog'
dbus set 'softcenter_module_netwatchdog_title=网络守护'
dbus set "softcenter_module_netwatchdog_version=$version"
dbus set 'softcenter_module_netwatchdog_description=监控外网与 DNS，持续故障时自动恢复'
dbus set 'softcenter_module_netwatchdog_home_url=Module_netwatchdog.asp'
