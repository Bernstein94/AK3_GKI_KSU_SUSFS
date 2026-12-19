#!/system/bin/sh
# uninstall.sh — cleanup when the module is removed.
#
# The module's own folder (firmware + .ko files) is deleted automatically
# by the root manager; this only cleans up what post-fs-data.sh created
# outside that folder (the log file).
#
# Loaded modules are not force-removed — rmmod can fail or hang if something
# still holds them. On next reboot nothing loads them anyway, so they're gone
# cleanly then. Removal is best-effort, reverse dependency order.

LOG=/data/adb/nethunter.log

for m in ath9k_htc ath9k_common ath9k_hw ath \
         ath11k ath10k_usb ath10k_pci ath10k_core \
         rtl8812au rtl8188eu rtl8192cu rtl8187 rtl8xxxu rtlwifi rtl_core \
         rt2800usb rt2800lib rt2x00usb rt2x00lib \
         mt76x2u mt76x2e mt76x2_lib mt7601u mt76_core mt76; do
  if lsmod | grep -q "^$m "; then
    rmmod "$m" 2>/dev/null
  fi
done

# Remove the stray log this module wrote outside its own folder.
rm -f "$LOG"
