#!/system/bin/sh
# post-fs-data.sh — NetHunter module early init.
#
# Runs in init's mount namespace, the same namespace ueventd lives in.
# Firmware is served via Magic Mount from system/vendor/firmware/.
# Modules are loaded from modules/ next to the vendor wireless stack.
#
# Nothing touches the vendor wireless stack. cfg80211.ko and mac80211.ko
# come from /vendor/lib/modules and stay theirs; we only add the Wi-Fi
# driver .ko files next to them.

MODDIR=${0%/*}
LOG=/data/adb/nethunter.log

log() { echo "$(date '+%Y-%m-%d %H:%M:%S') $*" >> "$LOG"; }

# Keep only the latest run
[ -f "$LOG" ] && [ "$(stat -c %s "$LOG" 2>/dev/null || echo 0)" -gt 65536 ] && rm -f "$LOG"

log "--- post-fs-data ---"

# --- firmware SELinux label --------------------------------------------
# ueventd reads in Enforcing mode and expects vendor_firmware_file label.
FW_DIR="$MODDIR/system/vendor/firmware"
if [ -d "$FW_DIR" ]; then
  chcon u:object_r:vendor_firmware_file:s0 "$FW_DIR" 2>/dev/null
  find "$FW_DIR" -type f -exec chcon u:object_r:vendor_firmware_file:s0 {} \; 2>/dev/null
  log "firmware: labels applied"
fi

# --- modules -----------------------------------------------------------
# Load order matters: dependent modules first.
if [ -d "$MODDIR/modules" ]; then
  # ath/ath9k_hw/ath9k_common before ath9k_htc; rtl_core before rtl drivers;
  # mac80211/cfg80211 must already be present from vendor stack.
  for m in ath ath9k_hw ath9k_common ath9k_htc \
           ath10k_core ath10k_pci ath10k_usb ath11k \
           rtl_core rtlwifi rtl8xxxu rtl8187 rtl8192cu rtl8188eu rtl8812au \
           rt2x00lib rt2x00usb rt2800lib rt2800usb \
           mt76 mt76_core mt7601u mt76x2_lib mt76x2e mt76x2u; do
    if lsmod | grep -q "^$m "; then
      log "$m: already loaded, skipping"
      continue
    fi
    KO="$MODDIR/modules/$m.ko"
    if [ ! -f "$KO" ]; then
      continue
    fi
    if insmod "$KO" 2>>"$LOG"; then
      log "$m: loaded"
    else
      log "ERROR: insmod $m failed (see dmesg)"
    fi
  done
fi

log "done: $(lsmod 2>/dev/null | grep -cE '^(ath|rtl|rt|mt76)' ) net modules loaded"
