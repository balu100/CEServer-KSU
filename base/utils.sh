#!/system/bin/sh
MODPATH=${0%/*}
PATH=$PATH:/data/adb/ap/bin:/data/adb/magisk:/data/adb/ksu/bin

exec 2> "$MODPATH/logs/utils.log"
set -x

CESERVER_PORT="${CESERVER_PORT:-52736}"
CESERVER_DIR="${CESERVER_DIR:-/data/cheatengine}"
CESERVER_BIN="$CESERVER_DIR/ceserver"

prepare_ceserver_dir() {
  mkdir -p "$CESERVER_DIR" || return 1

  cp -f "$MODPATH/payload/ceserver" "$CESERVER_BIN" || return 1
  cp -f "$MODPATH/payload/libceserver-extension.so" "$CESERVER_DIR/libceserver-extension.so" || return 1
  cp -f "$MODPATH/payload/libMonoDataCollector.so" "$CESERVER_DIR/libMonoDataCollector.so" || return 1

  chmod 0755 "$CESERVER_BIN" \
    "$CESERVER_DIR/libceserver-extension.so" \
    "$CESERVER_DIR/libMonoDataCollector.so" || return 1
}

set_module_description() {
  sed -i "s/^description=.*/description=$1/g" "$MODPATH/module.prop"
}

start_ceserver() {
  if busybox pgrep -f "$CESERVER_BIN" >/dev/null; then
    echo "[-] ceserver is already running"
    return 0
  fi

  prepare_ceserver_dir || {
    echo "[-] Failed to prepare $CESERVER_DIR"
    return 1
  }

  export LD_LIBRARY_PATH="$CESERVER_DIR:${LD_LIBRARY_PATH}"
  export HOME="$MODPATH"
  nohup "$CESERVER_BIN" -p "$CESERVER_PORT" >/dev/null 2>&1 &
}

stop_ceserver() {
  busybox pkill -f "$CESERVER_BIN"
}

check_ceserver_is_up() {
  [ -n "$1" ] && timeout="$1" || timeout=6
  counter=0

  while [ "$counter" -lt "$timeout" ]; do
    if busybox pgrep -f "$CESERVER_BIN" >/dev/null; then
      echo "[-] ceserver is running from $CESERVER_DIR on port $CESERVER_PORT"
      set_module_description "Run Cheat Engine ceserver on boot: active"
      return 0
    fi
    echo "[-] Waiting for ceserver to start: $counter"
    counter=$((counter + 1))
    sleep 1
  done

  set_module_description "Run Cheat Engine ceserver on boot: failed"
  return 1
}

wait_for_boot() {
  while true; do
    result="$(getprop sys.boot_completed)"
    if [ $? -ne 0 ]; then
      exit 1
    elif [ "$result" = "1" ]; then
      break
    fi
    sleep 3
  done
}

#EOF
