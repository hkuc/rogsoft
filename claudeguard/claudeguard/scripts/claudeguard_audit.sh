#!/bin/sh
set -eu
chain=CLAUDEGUARD_DNS

rules() {
  filter=$1
  if "$filter" -n -L "$chain" >/dev/null 2>&1; then
    "$filter" -F "$chain"
  else
    "$filter" -N "$chain"
  fi
  for domain in anthropic.com claude.ai claude.com claudeusercontent.com claudemcpcontent.com; do
    left=${domain%.*}
    right=${domain##*.}
    pattern=$(printf '|%02x|%s|%02x|%s|00|' "${#left}" "$left" "${#right}" "$right")
    "$filter" -A "$chain" -m string --algo bm --icase --hex-string "$pattern" \
      -m limit --limit 20/minute --limit-burst 10 -j LOG --log-prefix "CG-DNS $domain "
  done
  for proto in tcp udp; do
    "$filter" -C INPUT -i br+ -p "$proto" --dport 53 -j "$chain" 2>/dev/null ||
      "$filter" -I INPUT 1 -i br+ -p "$proto" --dport 53 -j "$chain"
  done
}

remove_rules() {
  filter=$1
  for proto in tcp udp; do
    while "$filter" -C INPUT -i br+ -p "$proto" --dport 53 -j "$chain" 2>/dev/null; do
      "$filter" -D INPUT -i br+ -p "$proto" --dport 53 -j "$chain"
    done
  done
  if "$filter" -n -L "$chain" >/dev/null 2>&1; then
    "$filter" -F "$chain"
    "$filter" -X "$chain"
  fi
}

case "${1:-}" in
  apply)
    rules /usr/sbin/iptables
    if [ -x /usr/sbin/ip6tables ] && [ -r /proc/net/ip6_tables_names ]; then rules /usr/sbin/ip6tables; fi
    ;;
  remove)
    remove_rules /usr/sbin/iptables
    if [ -x /usr/sbin/ip6tables ] && [ -r /proc/net/ip6_tables_names ]; then remove_rules /usr/sbin/ip6tables; fi
    ;;
  *) exit 2 ;;
esac
