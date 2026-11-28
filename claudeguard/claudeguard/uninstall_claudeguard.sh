#!/bin/sh
set -eu
base=/jffs/addons/claudeguard
hook=/jffs/scripts/firewall-start
if cmp -s "$hook" "$base/guard-hook.sh"; then
  cp "$base/guard-original.sh" "$hook.claudeguard-next"
  chmod 755 "$hook.claudeguard-next"
  mv "$hook.claudeguard-next" "$hook"
fi
if [ -x /koolshare/scripts/claudeguard_audit.sh ]; then /koolshare/scripts/claudeguard_audit.sh remove; fi
for file in /koolshare/scripts/claudeguard_audit.sh /koolshare/scripts/claudeguard_status.sh \
  /koolshare/webs/Module_claudeguard.asp /koolshare/res/claudeguard.css /koolshare/res/claudeguard.js \
  /koolshare/res/claudeguard-panel.css /koolshare/res/claudeguard-panel.js /koolshare/res/claudeguard-scroll.css \
  /koolshare/res/claudeguard-logs.css /koolshare/res/claudeguard-logs.js \
  /koolshare/res/icon-claudeguard.png "$base/ui-token" "$base/Module_claudeguard.asp" \
  "$base/guard-original.sh" "$base/guard-hook.sh"; do
  if [ -f "$file" ]; then rm "$file"; fi
done
rmdir "$base" 2>/dev/null || true
for key in name title version description home_url install; do /usr/bin/dbus remove "softcenter_module_claudeguard_$key"; done
