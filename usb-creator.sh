#!/usr/bin/env bash
set -euo pipefail

if [ "$#" -ne 2 ]; then
  echo "Usage: $0 /dev/diskN /path/to/windows.iso"
  exit 1
fi

DEV="$1"
ISO="$2"

if [ ! -f "$ISO" ]; then
  echo "ISO not found: $ISO"
  exit 1
fi

# CHECK DEPENDENCIES
if ! command -v wimlib-imagex >/dev/null 2>&1; then
  echo "wimlib-imagex not found. Install via: brew install wimlib"
  exit 1
fi

if ! command -v rsync >/dev/null 2>&1; then
  echo "rsync not found. Install via brew or xcode-select."
  exit 1
fi

echo ">>> Using device: $DEV"
diskutil info "$DEV" | grep "Device / Media Name" || true

read -p "This will ERASE $DEV completely. Type 'YES' to continue: " CONFIRM
if [ "$CONFIRM" != "YES" ]; then
  echo "Aborted."
  exit 1
fi

echo ">>> Unmounting $DEV"
diskutil unmountDisk "$DEV" || true

echo ">>> Erasing and creating GPT + FAT32 windows on $DEV"
diskutil eraseDisk MS-DOS WINDOWS GPT "$DEV"

# On GPT map, partition 2 is the data partition (s1 is EFI)
PART="${DEV}s2"

echo ">>> Ensuring WINDOWS partition is mounted"
diskutil mount "$PART" || true

# Detect the actual mount point dynamically
DST=$(diskutil info "$PART" | grep "Mount Point" | cut -d : -f 2- | xargs)

if [ -z "$DST" ] || [ ! -d "$DST" ]; then
  echo "Failed to detect destination mount point. Partition might not be mounted."
  exit 1
fi
echo ">>> Destination detected at: $DST"

echo ">>> Mounting ISO: $ISO"
TMP_MOUNT="/tmp/windows_iso_mount_$$"

if mount | grep -q "$TMP_MOUNT"; then
    hdiutil detach "$TMP_MOUNT" -force || true
fi

rm -rf "$TMP_MOUNT"
mkdir -p "$TMP_MOUNT"

if ! hdiutil attach "$ISO" -mountpoint "$TMP_MOUNT" -nobrowse; then
    echo "ERROR: Failed to mount ISO."
    exit 1
fi

SRC="$TMP_MOUNT"
if [ ! -d "$SRC" ]; then
  echo "Could not mount ISO."
  rmdir "$TMP_MOUNT"
  exit 1
fi
echo ">>> ISO mounted at: $SRC"

# CHECK FOR INSTALL.WIM vs INSTALL.ESD
if [ -f "$SRC/sources/install.esd" ]; then
    echo "ERROR: This ISO contains 'install.esd' instead of 'install.wim'."
    echo "wimlib-imagex works best with .wim files. You may need to convert ESD to WIM first."
    hdiutil detach "$SRC" -quiet
    rmdir "$SRC"
    exit 1
fi

if [ ! -f "$SRC/sources/install.wim" ]; then
    echo "ERROR: Could not find 'sources/install.wim' in the ISO."
    hdiutil detach "$SRC" -quiet
    rmdir "$SRC"
    exit 1
fi

echo ">>> Copying files (excluding sources/install.wim due to FAT32 limits)..."
rsync -av --exclude='sources/install.wim' "$SRC/" "$DST/"

echo ">>> Splitting install.wim into FAT32-safe SWM chunks..."
# 3800MB is safe for FAT32 (max 4GiB)
wimlib-imagex split "$SRC/sources/install.wim" "$DST/sources/install.swm" 3800

echo ">>> Syncing buffers..."
sync

echo ">>> Unmounting ISO..."
hdiutil detach "$SRC" -quiet || true
rmdir "$SRC" || true

echo ">>> Ejecting USB device $DEV..."
diskutil eject "$DEV" || true

echo ">>> Done! Windows Installer USB created."
