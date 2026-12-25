#!/system/bin/sh
# All firewall changes are limited to these four rules. No chains are flushed.
set -u
umask 077
MODDIR=$(CDPATH= cd -- "${0%/*}" && pwd) || exit 1
BIN="$MODDIR/payload/ceserver"
STATE="$MODDIR/state"
PORT=52736
DISC=3296
TAG=ksu-ceserver-guard-v1
CHAIN=KSU_CE_USB_GUARD
IPT=/system/bin/iptables
[ "$(id -u)" = 0 ] || { echo 'Root required'; exit 1; }
mkdir -p "$STATE" || exit 1
chmod 0700 "$STATE" || exit 1
boot=$(cat /proc/sys/kernel/random/boot_id) || exit 1
[ -n "$boot" ] || exit 1
if [ "$(cat "$STATE/boot_id" 2>/dev/null)" != "$boot" ]; then
  rm -f "$STATE/server.pid" "$STATE/ready" "$STATE/stop"
  rmdir "$STATE/lock" 2>/dev/null || :
  printf '%s\n' "$boot" > "$STATE/boot_id" || exit 1
fi
# Rule specs are deliberately fixed, not injected via user configuration.
rule() {
  op=$1; n=$2
  case "$n" in
    1) set -- INPUT -p tcp --dport "$PORT" ! -i lo -m comment --comment "$TAG" -j DROP ;;
    2) set -- OUTPUT -o lo -p tcp --dport "$PORT" -m comment --comment "$TAG" -j "$CHAIN" ;;
    3) set -- INPUT -p udp --dport "$DISC" -m comment --comment "$TAG" -j DROP ;;
    4) set -- OUTPUT -p udp --sport "$DISC" -m comment --comment "$TAG" -j DROP ;;
    *) return 1 ;;
  esac
  chain=$1; shift
  if [ "$op" = -I ]; then
    "$IPT" -w 2 -I "$chain" 1 "$@"
  else
    "$IPT" -w 2 "$op" "$chain" "$@"
  fi
}
# Check that the exact rules exist and precede other rules in their chains.
# Android may reset its firewall: the supervisor stops the server on detection.
guard_ok() {
  for n in 1 2 3 4; do rule -C "$n" || return 1; done
  "$IPT" -w 2 -C "$CHAIN" -m owner --uid-owner 0 -j RETURN || return 1
  "$IPT" -w 2 -C "$CHAIN" -m owner --uid-owner 2000 -j RETURN || return 1
  "$IPT" -w 2 -C "$CHAIN" -j DROP || return 1
  chain_rules=$("$IPT" -w 2 -S "$CHAIN") || return 1
  # Exactly these three rules, in this order; no unexpected extra rules.
  printf '%s\n' "$chain_rules" | awk -v c="$CHAIN" '$1=="-A"{n++; if(n==1 && ($0 !~ /--uid-owner 0 -j RETURN$/)) bad=1; if(n==2 && ($0 !~ /--uid-owner 2000 -j RETURN$/)) bad=1; if(n==3 && ($0 != "-A "c" -j DROP")) bad=1} END{exit (n!=3 || bad)}' || return 1
  for chain in INPUT OUTPUT; do
    rules=$("$IPT" -w 2 -S "$chain") || return 1
    count=$(printf '%s\n' "$rules" | awk -v c="$chain" -v t="$TAG" '$1=="-A" && $2==c {if (index($0,t)) n++; else exit} END{print n+0}')
    [ "$count" -ge 2 ] || return 1
  done
}
guard_remove() {
  "$IPT" -w 2 -S INPUT >/dev/null || return 1
  "$IPT" -w 2 -S OUTPUT >/dev/null || return 1
  rc=0
  for n in 1 2 3 4; do
    while rule -C "$n" >/dev/null 2>&1; do rule -D "$n" || { rc=1; break; }; done
  done
  # Delete only the module-owned rules; never flush an unrelated chain.
  if "$IPT" -w 2 -S "$CHAIN" >/dev/null 2>&1; then
    for u in 0 2000; do
      while "$IPT" -w 2 -C "$CHAIN" -m owner --uid-owner "$u" -j RETURN >/dev/null 2>&1; do
        "$IPT" -w 2 -D "$CHAIN" -m owner --uid-owner "$u" -j RETURN || { rc=1; break; }
      done
    done
    while "$IPT" -w 2 -C "$CHAIN" -j DROP >/dev/null 2>&1; do
      "$IPT" -w 2 -D "$CHAIN" -j DROP || { rc=1; break; }
    done
    "$IPT" -w 2 -X "$CHAIN" || rc=1
  fi
  return "$rc"
}
guard_install() {
  [ -x "$IPT" ] || return 1
  # Verify filter table is available before modifying it.
  "$IPT" -w 2 -S INPUT >/dev/null || return 1
  guard_remove || return 1
  "$IPT" -w 2 -N "$CHAIN" || return 1
  for u in 0 2000; do
    "$IPT" -w 2 -A "$CHAIN" -m owner --uid-owner "$u" -j RETURN || { guard_remove; return 1; }
  done
  "$IPT" -w 2 -A "$CHAIN" -j DROP || { guard_remove; return 1; }
  for n in 1 2 3 4; do rule -I "$n" || { guard_remove; return 1; }; done
  guard_ok || { guard_remove; return 1; }
}
valid_pid() {
  case "$1" in ''|*[!0-9]*) return 1;; esac
  [ "$1" -gt 1 ] && [ "$(readlink "/proc/$1/exe" 2>/dev/null)" = "$BIN" ]
}
server_pid() {
  p=$(cat "$STATE/server.pid" 2>/dev/null) || return 1
  valid_pid "$p" || return 1
  printf '%s\n' "$p"
}
# Check the actual listener inode belongs to this process, not another app.
listener_ok() {
  p=$1
  hex=$(printf '%04X' "$PORT")
  inodes=$(awk -v port=":$hex" '$2 ~ (port "$") && $4=="0A" {print $10}' /proc/net/tcp 2>/dev/null) || return 1
  [ -n "$inodes" ] || return 1
  for fd in /proc/"$p"/fd/*; do
    target=$(readlink "$fd" 2>/dev/null) || continue
    for inode in $inodes; do [ "$target" = "socket:[$inode]" ] && return 0; done
  done
  return 1
}
stop_server() {
  p=$(server_pid) || return 0
  kill -TERM "$p" 2>/dev/null || :
  for i in 1 2 3; do valid_pid "$p" || return 0; sleep 1; done
  valid_pid "$p" && kill -KILL "$p" 2>/dev/null
  sleep 1
  ! valid_pid "$p"
}
cleanup() {
  if stop_server; then
    if [ -n "${child:-}" ]; then
      # A child which has not execed yet must not start after guard removal.
      kill -KILL "$child" 2>/dev/null || :
      wait "$child" 2>/dev/null || :
    fi
    guard_remove || { echo 'WARNING: firewall cleanup incomplete; reboot clears volatile rules.'; return 1; }
    rm -f "$STATE/server.pid" "$STATE/ready" "$STATE/stop"
  else
    echo 'ERROR: server still running; firewall guard retained.'
    return 1
  fi
  rmdir "$STATE/lock" 2>/dev/null || :
}
supervise() {
  trap 'exit 0' HUP INT TERM
  trap 'cleanup' EXIT
  if ! guard_install; then echo 'ERROR: cannot install verified firewall guard'; exit 1; fi
  cd "$MODDIR/payload" || exit 1
  export LD_LIBRARY_PATH="$MODDIR/payload"
  export HOME="$STATE"
  "$BIN" -p "$PORT" >>"$STATE/server.log" 2>&1 &
  child=$!
  printf '%s\n' "$child" > "$STATE/server.pid"
  for i in 1 2 3 4 5; do
    if valid_pid "$child" && listener_ok "$child" && guard_ok; then
      : > "$STATE/ready"; break
    fi
    sleep 1
  done
  [ -f "$STATE/ready" ] || { echo 'ERROR: server or listener verification failed'; exit 1; }
  while [ ! -f "$STATE/stop" ] && [ ! -f "$MODDIR/disable" ] && [ ! -f "$MODDIR/remove" ] && valid_pid "$child"; do
    guard_ok >/dev/null 2>&1 || { echo 'ERROR: firewall guard changed; stopping server'; break; }
    sleep 1
  done
}
case "${1:-status}" in
  supervise) supervise ;;
  start)
    [ ! -f "$MODDIR/disable" ] && [ ! -f "$MODDIR/remove" ] || { echo 'Module disabled or pending removal'; exit 1; }
    mkdir "$STATE/lock" 2>/dev/null || { echo 'Already running or stale lock; use Stop first'; exit 1; }
    rm -f "$STATE/stop" "$STATE/ready" "$STATE/server.pid"
    : > "$STATE/server.log"; : > "$STATE/guard.log"
    nohup /system/bin/sh "$MODDIR/control.sh" supervise >>"$STATE/guard.log" 2>&1 </dev/null &
    for i in 1 2 3 4 5 6 7 8 9 10 11 12; do
      if [ -f "$STATE/ready" ] && server_pid >/dev/null && guard_ok; then
        echo "CEServer ready; use USB ADB forward tcp:$PORT tcp:$PORT"; exit 0
      fi
      [ -d "$STATE/lock" ] || break
      sleep 1
    done
    : > "$STATE/stop"
    echo 'Startup not verified. See state/guard.log and state/server.log.'; exit 1 ;;
  stop)
    : > "$STATE/stop"
    if [ -d "$STATE/lock" ]; then had_lock=1; else had_lock=0; fi
    for i in 1 2 3 4 5 6 7 8; do [ -d "$STATE/lock" ] || break; sleep 1; done
    # Recover stale locks if a supervisor was unexpectedly killed.
    if server_pid >/dev/null; then
      echo 'Supervisor did not stop server; guard retained. Reboot or retry Stop.'; exit 1
    fi
    if [ -d "$STATE/lock" ]; then
      echo 'Supervisor lock still present; reboot to clear processes. Do not start again until resolved.'; exit 1
    fi
    [ "$had_lock" = 1 ] || guard_remove || exit 1
    rm -f "$STATE/stop" "$STATE/ready" "$STATE/server.pid"
    echo 'CEServer stopped.' ;;
  toggle)
    if [ -d "$STATE/lock" ]; then exec /system/bin/sh "$MODDIR/control.sh" stop; fi
    exec /system/bin/sh "$MODDIR/control.sh" start ;;
  status)
    if p=$(server_pid) && listener_ok "$p" && guard_ok; then echo "Ready (PID $p)"; else echo 'Stopped or not verified'; fi ;;
  *) echo 'Usage: control.sh start|stop|status|toggle'; exit 2 ;;
esac
