#!/bin/sh
# Pure policy: state is supplied by the caller; this file performs no actions.
wd_decide() {
    WD_ACTION=WAIT
    if [ "$WD_UPTIME" -lt "$BOOT_GRACE" ]; then WD_ACTION=BOOT_GRACE
    elif [ "$WD_HEALTH" = HEALTHY ]; then WD_ACTION=HEALTHY
    elif [ "$WD_HEALTH" = UNKNOWN ]; then WD_ACTION=UNKNOWN
    elif [ "$WD_COUNT" -lt 6 ] || [ "$WD_ELAPSED" -lt "$FAIL_SECONDS" ]; then WD_ACTION=WAIT
    elif [ "$WD_CLOCK_OK" != 1 ]; then WD_ACTION=CLOCK_UNSYNC
    elif [ "$WD_HISTORY_OK" != 1 ]; then WD_ACTION=HISTORY_INVALID
    elif [ "$WD_LAST_REBOOT" -gt "$WD_NOW" ]; then WD_ACTION=CLOCK_ROLLBACK
    elif [ "$WD_LAST_REBOOT" -gt 0 ] && [ $((WD_NOW - WD_LAST_REBOOT)) -lt "$REBOOT_COOLDOWN" ]; then WD_ACTION=COOLDOWN
    else WD_ACTION=REBOOT
    fi
}
