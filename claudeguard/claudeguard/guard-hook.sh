#!/bin/sh
set -e
/jffs/scripts/claude-proxy-guard apply
exec /koolshare/scripts/claudeguard_audit.sh apply
