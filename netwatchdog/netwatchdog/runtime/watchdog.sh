#!/bin/sh
# ASUSWRT-Merlin: read-only probes, bounded automatic reboot recovery.
PATH=/sbin:/bin:/usr/sbin:/usr/bin
export PATH
BASE=/jffs/addons/router-net-watchdog
RUN=/tmp/router-net-watchdog
JOB=RouterNetWatchdog
umask 077

die() { printf '%s\n' "$*" >&2; exit 1; }
numeric() { case "$1" in ''|*[!0-9]*) return 1;; *) return 0;; esac; }
load_config() {
    FAIL_SECONDS=300 BOOT_GRACE=600 REBOOT_COOLDOWN=21600 AUTO_REBOOT=1
    [ -f "$BASE/config.conf" ] && . "$BASE/config.conf"
    numeric "$FAIL_SECONDS" && numeric "$BOOT_GRACE" && numeric "$REBOOT_COOLDOWN" || die 'Invalid configuration'
    [ "$FAIL_SECONDS" -ge 300 ] && [ "$BOOT_GRACE" -ge 600 ] && [ "$REBOOT_COOLDOWN" -ge 21600 ] || die 'Configuration below safety minimum'
    case "$AUTO_REBOOT" in 0|1) :;; *) die 'Invalid recovery mode';; esac
    . "$BASE/policy.sh" || exit 1
}
log_event() {
    message="$(date '+%Y-%m-%d %H:%M:%S') $*"
    logger -t router-net-watchdog "$*"
    if [ -f "$BASE/events.log" ] && [ "$(wc -c < "$BASE/events.log")" -gt 65536 ]; then
        mv -f "$BASE/events.log" "$BASE/events.log.1"
    fi
    printf '%s\n' "$message" >> "$BASE/events.log"
}
schedule() {
    [ -f "$BASE/DISABLED" ] && exit 0
    cru a "$JOB" "* * * * * $BASE/watchdog.sh check"
    logger -t router-net-watchdog 'Minute health checks scheduled'
}
acquire_lock() {
    mkdir -p "$RUN" || exit 1
    exec 9>"$RUN/check.lock"
    flock -n 9 || exit 0
    trap 'rm -f "$RUN/dns.$$"' EXIT
    trap 'exit 1' HUP INT TERM
}
dns_probe() {
    # This firmware has no timeout applet. Bound each nslookup to five seconds.
    nslookup "$1" 127.0.0.1 > "$RUN/dns.$$" 2>&1 &
    dns_pid=$!
    ( sleep 5; kill "$dns_pid" 2>/dev/null ) &
    timer_pid=$!
    wait "$dns_pid" 2>/dev/null
    dns_result=$?
    kill "$timer_pid" 2>/dev/null
    wait "$timer_pid" 2>/dev/null
    [ "$dns_result" -eq 0 ] && grep -q '^Name:' "$RUN/dns.$$"
}
probe() {
    WD_HEALTH=UNKNOWN
    NET_OK=0 DNS_OK=0 REASON=unknown
    WAN_STATE=$(nvram get wan0_state_t)
    WAN_PROTO=$(nvram get wan0_proto)
    WAN_IF=$(nvram get wan0_gw_ifname)
    if [ -z "$WAN_IF" ] && [ "$WAN_PROTO" = pppoe ]; then WAN_IF=$(nvram get wan0_pppoe_ifname); fi
    [ -n "$WAN_IF" ] || { WD_HEALTH=FAILED; REASON=wan_interface_missing; return; }
    for target in 223.5.5.5 119.29.29.29; do
        if ping -I "$WAN_IF" -c 1 -W 2 "$target" >/dev/null 2>&1; then NET_OK=1; break; fi
    done
    if [ "$NET_OK" -eq 0 ]; then
        # Any HTTP response proves a return path even if the server redirects.
        http_code=$(curl --interface "$WAN_IF" --noproxy '*' -I -s --connect-timeout 3 --max-time 5 -o /dev/null -w '%{http_code}' http://1.1.1.1/ 2>/dev/null)
        case "$http_code" in [1-5][0-9][0-9]) NET_OK=1;; esac
    fi
    if dns_probe www.baidu.com || dns_probe www.qq.com; then DNS_OK=1; fi
    if [ "$NET_OK" -eq 1 ] && [ "$DNS_OK" -eq 1 ]; then
        WD_HEALTH=HEALTHY REASON=ok
    elif [ "$NET_OK" -eq 0 ]; then
        WD_HEALTH=FAILED REASON=wan_unreachable
    else
        WD_HEALTH=FAILED REASON=local_dns_unresponsive
    fi
}
write_status() {
    {
        printf 'checked_at=%s\nchecked_epoch=%s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$WD_NOW"
        printf 'health=%s\nreason=%s\naction=%s\n' "$WD_HEALTH" "$REASON" "$WD_ACTION"
        printf 'wan_state=%s\nwan_interface=%s\nexternal_reachable=%s\nlocal_dns_ok=%s\n' "$WAN_STATE" "$WAN_IF" "$NET_OK" "$DNS_OK"
        printf 'failure_samples=%s\nfailure_seconds=%s\nuptime_seconds=%s\n' "$WD_COUNT" "$WD_ELAPSED" "$WD_UPTIME"
    } > "$RUN/status.new"
    mv -f "$RUN/status.new" "$RUN/status"
}
evidence() {
    {
        date; uptime; free
        printf '\nPolicy: reason=%s samples=%s duration=%s action=%s\n' "$REASON" "$WD_COUNT" "$WD_ELAPSED" "$WD_ACTION"
        for key in wan0_state_t wan0_sbstate_t wan0_auxstate_t wan0_proto wan0_ipaddr wan0_gateway wan0_dns; do
            printf '%s=%s\n' "$key" "$(nvram get "$key")"
        done
        ip route show; ip -6 route show default
        ip -s link show "$WAN_IF"
        netstat -lnptu 2>/dev/null | grep -E ':53 |:23453 '
        grep -E '^(server=|no-resolv|resolv-file=)' /etc/dnsmasq.conf
        printf '\nRecent network events:\n'
        tail -n 1200 /tmp/syslog.log | grep -E 'pppd|WAN_Connection|dnsmasq\[|router-net-watchdog|merlinclash|Magic Catling|out of memory|nf_conntrack'
    } > "$BASE/last-failure.txt.new" 2>&1
    mv -f "$BASE/last-failure.txt.new" "$BASE/last-failure.txt"
}
check_health() {
    if [ -f "$BASE/DISABLED" ] && [ "${1:-}" != dry-run ]; then exit 0; fi
    acquire_lock
    load_config
    WD_UPTIME=$(cut -d. -f1 /proc/uptime)
    WD_NOW=$(date +%s)
    numeric "$WD_UPTIME" && numeric "$WD_NOW" || die 'Cannot read clock'
    probe
    if [ "${1:-}" = dry-run ]; then
        printf 'DRY RUN: health=%s reason=%s wan=%s interface=%s external=%s dns=%s uptime=%s; no state update or reboot\n' "$WD_HEALTH" "$REASON" "$WAN_STATE" "$WAN_IF" "$NET_OK" "$DNS_OK" "$WD_UPTIME"
        exit 0
    fi
    WD_COUNT=0 WD_FIRST=0 WD_PREV=0 WD_ELAPSED=0
    if [ -f "$RUN/streak" ]; then
        read WD_COUNT WD_FIRST WD_PREV < "$RUN/streak"
        numeric "$WD_COUNT" && numeric "$WD_FIRST" && numeric "$WD_PREV" || { WD_COUNT=0; WD_FIRST=0; WD_PREV=0; }
    fi
    if [ "$WD_HEALTH" != FAILED ] || [ "$WD_UPTIME" -lt "$BOOT_GRACE" ]; then
        WD_COUNT=0 WD_FIRST=0
    else
        if [ "$WD_COUNT" -eq 0 ] || [ "$WD_UPTIME" -lt "$WD_PREV" ] || [ $((WD_UPTIME - WD_PREV)) -gt 180 ]; then
            WD_COUNT=1 WD_FIRST=$WD_UPTIME
        else
            WD_COUNT=$((WD_COUNT + 1))
        fi
        WD_ELAPSED=$((WD_UPTIME - WD_FIRST))
    fi
    WD_LAST_REBOOT=0 WD_HISTORY_OK=1
    if [ -f "$BASE/last-reboot" ]; then
        WD_LAST_REBOOT=$(cat "$BASE/last-reboot")
        numeric "$WD_LAST_REBOOT" || { WD_HISTORY_OK=0; WD_LAST_REBOOT=0; }
    fi
    WD_CLOCK_OK=0
    [ "$(nvram get ntp_ready)" = 1 ] && [ "$WD_NOW" -gt 1767225600 ] && WD_CLOCK_OK=1
    wd_decide
    if [ "$WD_ACTION" = REBOOT ] && [ "$AUTO_REBOOT" = 0 ]; then WD_ACTION=MONITOR_ONLY; fi
    printf '%s %s %s\n' "$WD_COUNT" "$WD_FIRST" "$WD_UPTIME" > "$RUN/streak.new"
    mv -f "$RUN/streak.new" "$RUN/streak"
    signature="$WD_HEALTH:$REASON:$WD_ACTION"
    previous=$(cat "$RUN/signature" 2>/dev/null)
    if [ "$signature" != "$previous" ]; then
        log_event "health=$WD_HEALTH reason=$REASON action=$WD_ACTION samples=$WD_COUNT seconds=$WD_ELAPSED"
        printf '%s\n' "$signature" > "$RUN/signature"
    fi
    write_status
    [ "$WD_ACTION" = REBOOT ] || exit 0
    [ -f "$BASE/DISABLED" ] && exit 0
    # Require durable storage: losing cooldown history could create a reboot loop.
    grep -q ' /jffs ' /proc/mounts || { log_event 'Reboot suppressed: /jffs not mounted'; exit 1; }
    evidence || { log_event 'Reboot suppressed: cannot save evidence'; exit 1; }
    printf '%s\n' "$WD_NOW" > "$BASE/last-reboot.new" && mv -f "$BASE/last-reboot.new" "$BASE/last-reboot" || { log_event 'Reboot suppressed: cannot persist cooldown'; exit 1; }
    log_event "Automatic reboot: $REASON after ${WD_ELAPSED}s; cooldown=${REBOOT_COOLDOWN}s"
    sync
    /sbin/reboot
}

case "${1:-status}" in
    start) schedule;;
    enable) rm -f "$BASE/DISABLED"; schedule;;
    disable) touch "$BASE/DISABLED"; cru d "$JOB"; logger -t router-net-watchdog 'Automatic checks disabled';;
    check) check_health;;
    dry-run) check_health dry-run;;
    status)
        if [ -f "$BASE/DISABLED" ]; then echo 'enabled=no'; else echo 'enabled=yes'; fi
        cru l | grep "$JOB"
        cat "$RUN/status" 2>/dev/null
        printf 'last_auto_reboot_epoch='; cat "$BASE/last-reboot" 2>/dev/null || echo 0
        ;;
    *) die 'Usage: watchdog.sh {status|dry-run|check|start|enable|disable}';;
esac
