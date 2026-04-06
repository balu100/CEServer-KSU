#!/system/bin/sh
MODPATH=${0%/*}
PATH=$PATH:/data/adb/ap/bin:/data/adb/magisk:/data/adb/ksu/bin

exec 2> "$MODPATH/logs/action.log"
set -x

. "$MODPATH/utils.sh"

[ -f "$MODPATH/disable" ] && {
  echo "[-] ceserver is disabled"
  set_module_description "Run Cheat Engine ceserver on boot: disabled"
  sleep 1
  exit 0
}

if busybox pgrep -f "$CESERVER_BIN" >/dev/null; then
  echo "[-] Stopping ceserver"
  stop_ceserver
else
  echo "[-] Starting ceserver"
  start_ceserver
fi

sleep 1
check_ceserver_is_up 1

#EOF
