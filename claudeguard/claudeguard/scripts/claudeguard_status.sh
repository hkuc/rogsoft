#!/bin/sh
. /koolshare/scripts/base.sh
umask 077
jq=/koolshare/bin/jq
base=/jffs/addons/claudeguard
request_id=$1
action=$2

reply() {
  if [ "$request_id" = cli ]; then
    printf '%s\n' "$1"
  else
    http_response "b64:$(printf '%s' "$1" | /bin/busybox base64 | tr -d '\n')"
  fi
}

case "$request_id" in cli) ;; ''|*[!0-9]*) exit 2 ;; esac
if [ ! -r "$base/ui-token" ]; then reply '{"ok":false,"error":"unavailable"}'; exit 1; fi
token=$(cat "$base/ui-token")
if [ -z "$token" ] || [ "$token" != "$3" ]; then
  reply '{"ok":false,"error":"unauthorized"}'; exit 1
fi
if [ "$action" != status ]; then reply '{"ok":false,"error":"unknown_action"}'; exit 2; fi

leases=$(
  if [ -r /var/lib/misc/dnsmasq.leases ]; then
    awk 'NF>=4 && $4!="*" {print $3 "\t" $4}' /var/lib/misc/dnsmasq.leases
  fi | "$jq" -Rn '[inputs | split("\t") | {key:.[0],value:.[1]}] | from_entries'
)
history=$(
  for file in /tmp/syslog.log-1 /tmp/syslog.log; do
    if [ -r "$file" ]; then grep -F 'CG-DNS ' "$file" || true; fi
  done | tail -n 100 | awk '
    {
      domain=""; source=""
      for(i=1;i<=NF;i++) {
        if($i=="CG-DNS") domain=$(i+1)
        if($i ~ /^SRC=/) source=substr($i,5)
      }
      if (domain!="" && source!="") print $1 " " $2 " " $3 "\t" source "\t" domain
    }
  ' | "$jq" -Rn --argjson leases "$leases" \
    '[inputs | split("\t") | {time:.[0],source:.[1],domain:.[2],device:($leases[.[1]] // "")}] | reverse'
)

live='[]'
controller=false
config=
for pid in $(pidof clash 2>/dev/null); do
  config=$(tr '\000' '\n' < "/proc/$pid/cmdline" | awk '$0=="-f" {getline; print; exit}')
  [ -r "$config" ] && break
done
case "$config" in
  /koolshare/merlinclash/yaml_use/*.yaml)
    if [ -r "$config" ]; then
      secret=$(awk '/^secret:/ {sub(/^secret:[[:space:]]*/,""); sub(/[[:space:]]*$/,""); if (/^".*"$/ || /^\047.*\047$/) $0=substr($0,2,length($0)-2); print; exit}' "$config")
      lan_ip=$(nvram get lan_ipaddr)
      if [ -n "$secret" ] && [ -n "$lan_ip" ] && response=$(/usr/sbin/curl --noproxy '*' -fsS --max-time 2 --header "Authorization: Bearer $secret" "http://$lan_ip:9990/connections" 2>/dev/null); then
        if rows=$(printf '%s' "$response" | "$jq" -c --argjson leases "$leases" '
          [.connections[]? | select((.metadata.host // "") | test("(^|\\.)(anthropic\\.com|claude\\.ai|claude\\.com|claudeusercontent\\.com|claudemcpcontent\\.com)$";"i"))
           | {time:.start,source:.metadata.sourceIP,domain:.metadata.host,device:($leases[.metadata.sourceIP] // ""),route:(.chains // [] | join(" → "))}]
          | sort_by(.time) | reverse | .[:100]
        '); then live=$rows; controller=true; fi
      fi
    fi
    ;;
esac

guard=false
/jffs/scripts/claude-proxy-guard status >/dev/null 2>&1 && guard=true
audit=false
/usr/sbin/iptables -C INPUT -i br+ -p udp --dport 53 -j CLAUDEGUARD_DNS 2>/dev/null && audit=true
result=$("$jq" -nc --argjson guard "$guard" --argjson audit "$audit" --argjson controller "$controller" \
  --argjson history "$history" --argjson connections "$live" \
  '{ok:true,guard:$guard,audit:$audit,controller:$controller,history:$history,connections:$connections}')
reply "$result"
