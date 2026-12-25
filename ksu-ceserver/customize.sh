#!/system/bin/sh
[ "$KSU" = true ] || abort 'KernelSU manager required'
[ "$BOOTMODE" = true ] || abort 'Install from running Android only'
[ "$ARCH" = arm64 ] || abort 'ARM64 only'
# Do not swap an active installation; old processes can survive hot upgrades.
for p in /proc/[0-9]*/exe; do
  exe=$(readlink "$p" 2>/dev/null) || continue
  case "$exe" in
    /data/cheatengine/ceserver*|/data/adb/modules/magisk-ceserver/payload/ceserver*)
      abort 'Stop existing CEServer before upgrading.' ;;
  esac
done
oldstate=/data/adb/modules/magisk-ceserver/state
if [ -d "$oldstate/lock" ] && [ "$(cat "$oldstate/boot_id" 2>/dev/null)" = "$(cat /proc/sys/kernel/random/boot_id)" ]; then
  abort 'Stop existing module action before upgrading.'
fi
cd "$MODPATH" || abort 'Invalid module path'
sha256sum -c SHA256SUMS || abort 'Payload checksum verification failed'
set_perm_recursive "$MODPATH" 0 0 0755 0644
set_perm "$MODPATH/payload/ceserver" 0 0 0700
set_perm "$MODPATH/payload/libceserver-extension.so" 0 0 0600
set_perm "$MODPATH/payload/libMonoDataCollector.so" 0 0 0600
for f in action.sh control.sh uninstall.sh; do
  set_perm "$MODPATH/$f" 0 0 0700
done
: > "$MODPATH/skip_mount"
if [ "${KSU_HAS_HOT_INSTALL:-false}" = true ]; then
  export MODULE_HOT_INSTALL_REQUEST=true
  ui_print '- Hot installation requested; no startup on install.'
else
  ui_print '- Manager does not advertise hot install; activation follows manager behavior.'
fi
ui_print '- Use Action to start/stop; no automatic startup.'
