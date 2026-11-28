#!/bin/sh
# Software Center JSON-RPC adapter. Never evaluate values coming from dbus.
. /koolshare/scripts/base.sh
BASE=/jffs/addons/router-net-watchdog
RUN=/tmp/router-net-watchdog
umask 077
reply() {
    # httpdb wraps response text without JSON escaping; base64 keeps the envelope valid.
    if [ "$1" = cli ]; then printf '%s\n' "$RESULT"; else http_response "b64:$(printf '%s' "$RESULT" | base64 | tr -d '\n')"; fi
}
fail() {
    RESULT=$(/koolshare/bin/jq -nc --arg message "$1" '{ok:false,message:$message}')
    reply "$REQUEST_ID"
    exit 1
}
REQUEST_ID=${1:-cli}
ACTION=${2:-status}
[ -x "$BASE/watchdog.sh" ] || fail '监控组件未安装，请重新安装插件。'
FAIL_SECONDS=300 BOOT_GRACE=600 REBOOT_COOLDOWN=21600 AUTO_REBOOT=1
. "$BASE/config.conf"
case "$ACTION" in
    status)
        enabled=1; [ -f "$BASE/DISABLED" ] && enabled=0
        scheduled=0; cru l | grep -q '#RouterNetWatchdog#' && scheduled=1
        RESULT=$(/koolshare/bin/jq -nc \
            --arg enabled "$enabled" --arg scheduled "$scheduled" \
            --arg delay "$FAIL_SECONDS" --arg grace "$BOOT_GRACE" --arg cooldown "$REBOOT_COOLDOWN" --arg auto "$AUTO_REBOOT" \
            --arg now "$(date +%s)" --arg last_reboot "$(cat "$BASE/last-reboot" 2>/dev/null)" \
            --arg status "$(cat "$RUN/status" 2>/dev/null)" \
            --arg events "$(tail -n 80 "$BASE/events.log" 2>/dev/null)" \
            --arg evidence "$(tail -c 16000 "$BASE/last-failure.txt" 2>/dev/null)" \
            '{ok:true,version:"1.0.0",enabled:$enabled,scheduled:$scheduled,delay:$delay,grace:$grace,cooldown:$cooldown,auto:$auto,now:$now,last_reboot:$last_reboot,status:$status,events:$events,evidence:$evidence}')
        ;;
    save)
        enabled=$(dbus get netwatchdog_enable)
        delay=$(dbus get netwatchdog_delay)
        grace=$(dbus get netwatchdog_grace)
        cooldown=$(dbus get netwatchdog_cooldown)
        auto=$(dbus get netwatchdog_auto)
        case "$enabled:$auto" in 0:0|0:1|1:0|1:1) :;; *) fail '监控开关或恢复模式无效。';; esac
        case "$delay" in 300|600|900|1800) :;; *) fail '连续故障阈值必须是 5、10、15 或 30 分钟。';; esac
        case "$grace" in 600|900|1800) :;; *) fail '开机保护必须是 10、15 或 30 分钟。';; esac
        case "$cooldown" in 21600|43200|86400) :;; *) fail '重启间隔必须是 6、12 或 24 小时。';; esac
        mkdir -p "$RUN"
        exec 9>"$RUN/check.lock"
        flock -x 9
        printf 'FAIL_SECONDS=%s\nBOOT_GRACE=%s\nREBOOT_COOLDOWN=%s\nAUTO_REBOOT=%s\n' "$delay" "$grace" "$cooldown" "$auto" > "$BASE/config.conf.new" || fail '无法写入设置。'
        chmod 600 "$BASE/config.conf.new"
        mv -f "$BASE/config.conf.new" "$BASE/config.conf" || fail '无法保存设置。'
        rm -f "$RUN/streak" "$RUN/signature" "$RUN/status"
        if [ "$enabled" = 1 ]; then "$BASE/watchdog.sh" enable; else "$BASE/watchdog.sh" disable; fi
        logger -t router-net-watchdog "Settings updated: enabled=$enabled auto=$auto delay=$delay grace=$grace cooldown=$cooldown"
        RESULT='{"ok":true,"message":"设置已保存，下次定时检查将在一分钟内执行。"}'
        ;;
    probe)
        output=$("$BASE/watchdog.sh" dry-run 2>&1)
        code=$?
        if [ "$code" -ne 0 ]; then fail '检测未能执行，请查看事件日志。'; fi
        [ -n "$output" ] || fail '后台正在检测，请稍后再试。'
        RESULT=$(/koolshare/bin/jq -nc --arg output "$output" '{ok:true,output:$output}')
        ;;
    *) fail '不支持的操作。';;
esac
[ -n "$RESULT" ] || fail '状态读取失败。'
reply "$REQUEST_ID"
