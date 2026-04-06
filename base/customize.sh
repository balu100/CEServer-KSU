#!/bin/sh
##########################################################################################
#
# Magisk Module Installer Script
#
##########################################################################################

SKIPMOUNT=false
PROPFILE=false
POSTFSDATA=false
LATESTARTSERVICE=true

REPLACE="
"

[ ! -d "$MODPATH/logs" ] && mkdir -p "$MODPATH/logs"

exec 2> "$MODPATH/logs/custom.log"
set -x

PATH=$PATH:/data/adb/ap/bin:/data/adb/magisk:/data/adb/ksu/bin

print_modname() {
  ui_print " "
  ui_print "    ********************************************"
  ui_print "    *          Magisk/KernelSU/APatch          *"
  ui_print "    *               CEServer 7.6               *"
  ui_print "    ********************************************"
  ui_print " "
}

on_install() {
  case "$ARCH" in
    arm64) F_ARCH=arm64 ;;
    arm) F_ARCH=arm ;;
    x64) F_ARCH=x86_64 ;;
    x86) F_ARCH=x86 ;;
    *) ui_print "Unsupported architecture: $ARCH"; abort ;;
  esac

  ui_print "- Detected architecture: $F_ARCH"

  if [ "$BOOTMODE" ] && [ "$KSU" ]; then
    ui_print "- Installing from KernelSU"
  elif [ "$BOOTMODE" ] && [ "$APATCH" ]; then
    ui_print "- Installing from APatch"
  elif [ "$BOOTMODE" ] && [ "$MAGISK_VER_CODE" ]; then
    ui_print "- Installing from Magisk"
  else
    ui_print "*********************************************************"
    ui_print "! Install from recovery is not supported"
    ui_print "! Please install from KernelSU, APatch, or Magisk app"
    abort "*********************************************************"
  fi

  ui_print "- Extracting ceserver payload"
  TARGET_DIR="$MODPATH/payload"
  mkdir -p "$TARGET_DIR"

  busybox unzip -qq -o "$ZIPFILE" "files/$F_ARCH/*" -d "$TARGET_DIR"
  mv "$TARGET_DIR/files/$F_ARCH/"* "$TARGET_DIR/"
  rmdir "$TARGET_DIR/files/$F_ARCH"
  rmdir "$TARGET_DIR/files"

  chmod 0755 "$TARGET_DIR/ceserver" "$TARGET_DIR/libceserver-extension.so" "$TARGET_DIR/libMonoDataCollector.so"
}

set_permissions() {
  set_perm_recursive "$MODPATH" 0 0 0755 0644
  set_perm "$MODPATH/payload/ceserver" 0 2000 0755 u:object_r:system_file:s0
  set_perm "$MODPATH/payload/libceserver-extension.so" 0 0 0755 u:object_r:system_file:s0
  set_perm "$MODPATH/payload/libMonoDataCollector.so" 0 0 0755 u:object_r:system_file:s0
}

print_modname
on_install
set_permissions

[ -f "$MODPATH/disable" ] && {
  string="description=Run Cheat Engine ceserver on boot: disabled"
  sed -i "s/^description=.*/$string/g" "$MODPATH/module.prop"
}

#EOF
