#!/sbin/sh
# Pixel Launcher (NexusLauncher 12) native installer utk OrangeFox/TWRP
# - Hapus AOSP Launcher3QuickStep + overlay recents lamanya
# - Pasang NexusLauncher priv-app + whitelist di system_ext
# - Pasang overlay recents QuickSwitchPixel di product
set -u
OUTFD="${OUTFD:-1}"
ui() { echo "ui_print $1" > /proc/self/fd/$OUTFD 2>/dev/null; echo "$1"; }

W="$(dirname "$0")"
[ -d "$W/payload" ] || W="/tmp/pixflash"
SLOT="$(getprop ro.boot.slot_suffix 2>/dev/null)"
ui "=================================="
ui " Pixel Launcher 12 (NexusLauncher)"
ui " slot aktif: ${SLOT:-?}"
ui "=================================="

mount_part() {
  _name="$1"
  _mp="$(grep "mapper/${_name}${SLOT} " /proc/mounts 2>/dev/null | cut -d' ' -f2 | head -1)"
  if [ -n "$_mp" ]; then
    mount -o rw,remount "$_mp" 2>/dev/null
    if [ "$_name" = "system" ] && [ -d "$_mp/system/app" ]; then echo "$_mp/system"; else echo "$_mp"; fi
    return 0
  fi
  case "$_name" in
    system) _std=/system_root ;;
    *) _std="/$_name" ;;
  esac
  mkdir -p "$_std" 2>/dev/null
  for _dev in "/dev/block/mapper/${_name}${SLOT}" "/dev/block/bootdevice/by-name/${_name}${SLOT}" "/dev/block/by-name/${_name}${SLOT}"; do
    if [ -b "$_dev" ]; then
      mount -t ext4 -o rw "$_dev" "$_std" 2>/dev/null || mount -o rw "$_dev" "$_std" 2>/dev/null
      if [ -d "$_std" ]; then
        if [ "$_name" = "system" ] && [ -d "$_std/system/app" ]; then echo "$_std/system"; else echo "$_std"; fi
        return 0
      fi
    fi
  done
  return 1
}

SYSEXT="$(mount_part system_ext)" || { ui "GAGAL mount system_ext${SLOT}"; exit 1; }
PROD="$(mount_part product)"       || { ui "GAGAL mount product${SLOT}"; exit 1; }
ui "system_ext -> $SYSEXT"
ui "product    -> $PROD"

for f in NexusLauncher.apk privapp-permissions-com.google.android.apps.nexuslauncher.xml QuickSwitchOverlayPixel.apk; do
  [ -f "$W/payload/$f" ] || { ui "GAGAL: payload/$f hilang"; exit 1; }
done

ui "Menghapus AOSP Launcher3 + overlay lama..."
rm -rf "$SYSEXT/priv-app/Launcher3QuickStep"
rm -f "$SYSEXT/etc/permissions/privapp-permissions-com.android.launcher3.xml"
rm -rf "$PROD/overlay/QuickSwitchOverlayAOSP"
if [ -d /data/data/com.android.launcher3 ]; then
  rm -rf /data/data/com.android.launcher3
  ui "data com.android.launcher3 ikut dihapus"
fi

ui "Menyalin Pixel Launcher native..."
mkdir -p "$SYSEXT/priv-app/NexusLauncher" "$SYSEXT/etc/permissions" "$PROD/overlay/QuickSwitchOverlayPixel" || { ui "GAGAL mkdir target (partisi RO?)"; exit 1; }
cp "$W/payload/NexusLauncher.apk" "$SYSEXT/priv-app/NexusLauncher/NexusLauncher.apk"
cp "$W/payload/privapp-permissions-com.google.android.apps.nexuslauncher.xml" "$SYSEXT/etc/permissions/privapp-permissions-com.google.android.apps.nexuslauncher.xml"
cp "$W/payload/QuickSwitchOverlayPixel.apk" "$PROD/overlay/QuickSwitchOverlayPixel/QuickSwitchOverlayPixel.apk"

ui "chmod 644 + chcon system_file..."
chmod 644 "$SYSEXT/priv-app/NexusLauncher/NexusLauncher.apk" "$SYSEXT/etc/permissions/privapp-permissions-com.google.android.apps.nexuslauncher.xml" "$PROD/overlay/QuickSwitchOverlayPixel/QuickSwitchOverlayPixel.apk"
for t in "$SYSEXT/priv-app/NexusLauncher/NexusLauncher.apk" "$SYSEXT/etc/permissions/privapp-permissions-com.google.android.apps.nexuslauncher.xml" "$PROD/overlay/QuickSwitchOverlayPixel/QuickSwitchOverlayPixel.apk"; do
  chcon u:object_r:system_file:s0 "$t" 2>/dev/null
done
sync

ui "Verifikasi:"
ls -l "$SYSEXT/priv-app/NexusLauncher/NexusLauncher.apk" "$SYSEXT/etc/permissions/privapp-permissions-com.google.android.apps.nexuslauncher.xml" "$PROD/overlay/QuickSwitchOverlayPixel/QuickSwitchOverlayPixel.apk"
ui "md5 NexusLauncher.apk (diharapkan 94e648ab5ca1f1737ed8489c8c93d1a4):"
md5sum "$SYSEXT/priv-app/NexusLauncher/NexusLauncher.apk" 2>/dev/null
ui "SELESAI. Reboot manual dari menu recovery."
