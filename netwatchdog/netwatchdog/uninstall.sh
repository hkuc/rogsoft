#!/bin/sh
set -eu
PATH=/koolshare/bin:/koolshare/scripts:/sbin:/bin:/usr/sbin:/usr/bin
export PATH
BASE=/jffs/addons/router-net-watchdog
mkdir -p "$BASE" /tmp/router-net-watchdog
touch "$BASE/DISABLED"
cru d RouterNetWatchdog
exec 9>/tmp/router-net-watchdog/check.lock
flock -x 9
for hook in /jffs/scripts/services-start /cifs2/scripts/services-start; do
    if [ -f "$hook" ] && grep -q '^# BEGIN router-net-watchdog$' "$hook"; then
        sed '/^# BEGIN router-net-watchdog$/,/^# END router-net-watchdog$/d' "$hook" > "$hook.netwatchdog-remove"
        chmod 755 "$hook.netwatchdog-remove"
        mv -f "$hook.netwatchdog-remove" "$hook"
    fi
done
rm -f /koolshare/webs/Module_netwatchdog.asp /koolshare/res/netwatchdog.js /koolshare/res/netwatchdog.css /koolshare/res/icon-netwatchdog.png /koolshare/scripts/netwatchdog_api.sh
rm -f "$BASE/watchdog.sh" "$BASE/policy.sh"
for key in name title description version install home_url md5; do dbus remove "softcenter_module_netwatchdog_$key"; done
for key in enable auto delay grace cooldown; do dbus remove "netwatchdog_$key"; done
logger -t router-net-watchdog 'Software Center plugin uninstalled; configuration and incident history retained'
echo '网络守护已卸载，配置、故障日志和冷却记录保留在 /jffs/addons/router-net-watchdog。'
rm -f /koolshare/scripts/uninstall_netwatchdog.sh
