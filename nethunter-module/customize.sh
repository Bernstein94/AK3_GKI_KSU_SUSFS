#!/system/bin/sh
# Install-time verification.
# The .ko modules are compiled against a specific kernel and rely on symbols
# GKI trims when nothing uses them (CONFIG_TRIM_UNUSED_KSYMS). On a kernel
# without the matching Wi-Fi driver configs, they won't load — better to find
# out now than after a reboot.

SKIPUNZIP=0

ui_print ""
ui_print "  NetHunter Support"
ui_print "  kernel: $(uname -r)"
ui_print ""

# Verify the kernel has at least one Wi-Fi driver config built as module.
HAS_MODULE=0
if [ -f /proc/config.gz ]; then
  for cfg in CONFIG_ATH9K_HTC CONFIG_ATH10K CONFIG_RTL8XXXU CONFIG_RTL8188EU CONFIG_RTL8812AU \
             CONFIG_RT2800USB CONFIG_MT7601U CONFIG_WLAN_VENDOR_ATH CONFIG_WLAN_VENDOR_REALTEK \
             CONFIG_WLAN_VENDOR_RALINK CONFIG_WLAN_VENDOR_MEDIATEK; do
    if zcat /proc/config.gz 2>/dev/null | grep -q "^${cfg}=m"; then
      HAS_MODULE=1
      break
    fi
  done
fi

if [ "$HAS_MODULE" -eq 0 ]; then
  ui_print "  ! No Wi-Fi driver found as module (=m) in this kernel."
  ui_print "  ! The .ko files will not load without matching kernel configs."
  ui_print "  ! Flash a kernel built with use_nethunter=true, then install again."
  abort "  ! Aborting."
fi

ui_print "  + kernel has Wi-Fi driver module support"

# The vendor wireless stack must be present — modules link against it.
if [ -f /vendor/lib/modules/cfg80211.ko ] || lsmod | grep -q "^cfg80211 "; then
  ui_print "  + vendor wireless stack found"
else
  ui_print "  ! cfg80211 not found, neither loaded nor in /vendor/lib/modules."
  ui_print "  ! The modules link against it; without it they won't work."
  abort "  ! Aborting."
fi

set_perm_recursive "$MODPATH" 0 0 0755 0644
set_perm "$MODPATH/post-fs-data.sh" 0 0 0755
set_perm "$MODPATH/service.sh" 0 0 0755
set_perm "$MODPATH/uninstall.sh" 0 0 0755

ui_print ""
ui_print "  Done. Reboot, plug in the antenna, then modules load automatically."
ui_print ""
