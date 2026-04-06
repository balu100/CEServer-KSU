#!/system/bin/sh
MODPATH=${0%/*}

exec 2> "$MODPATH/logs/service.log"
set -x

. "$MODPATH/utils.sh" || exit $?

wait_for_boot
start_ceserver
check_ceserver_is_up

#EOF
