#!/usr/bin/env bash
# Write the Yocto image to an SD card.
#
# Usage:  ./flash-sd.sh /dev/sdX [image.wic.zst]
#         ./flash-sd.sh -n /dev/sdX          (dry run: do all the checks, write nothing)
#
# Run `lsblk` first and use the disk that is your SD card (not a partition like /dev/sdb1).
#
# Without an image argument it uses the newest build:
#   yocto-builds/build_fsl-imx-xwayland/tmp/deploy/images/imx8mpevk/core-image-base-imx8mpevk.rootfs.wic.zst
#
# This writes every byte of the image, including the empty gap before the boot partition.
# That gap is where U-Boot keeps its saved environment (`saveenv`), so the new image starts
# with U-Boot's built-in defaults and not with settings saved on the card before.
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
DEFAULT_IMAGE="$HERE/yocto-builds/build_fsl-imx-xwayland/tmp/deploy/images/imx8mpevk/core-image-base-imx8mpevk.rootfs.wic.zst"

DRY_RUN=0
if [ "${1:-}" = "-n" ]; then
    DRY_RUN=1
    shift
fi

DEV="${1:-}"
IMAGE="${2:-$DEFAULT_IMAGE}"

die() { echo "ERROR: $*" >&2; exit 1; }

[ -n "$DEV" ] || die "no device given. Usage: $0 [-n] /dev/sdX [image.wic.zst]   (see lsblk)"
[ -b "$DEV" ] || die "$DEV is not a block device"
[ -f "$IMAGE" ] || die "image not found: $IMAGE"

# The image is compressed with zstd. zstdcat comes with the zstd package.
if ! command -v zstdcat >/dev/null 2>&1; then
    die "zstdcat is missing. Install it with: sudo apt-get install -y zstd"
fi

# Must be a whole disk, not a partition.
TYPE="$(lsblk -dno TYPE "$DEV")"
[ "$TYPE" = "disk" ] || die "$DEV is a '$TYPE', not a whole disk. Use the disk (e.g. /dev/sdb), not a partition (/dev/sdb1)"

# Refuse a disk that holds anything this computer is running from.
for mp in $(lsblk -nro MOUNTPOINTS "$DEV" | tr '\n' ' '); do
    case "$mp" in
        /|/boot|/boot/*|/home|/usr|/var|/etc|/opt|/snap/*|\[SWAP\])
            die "$DEV has $mp mounted. That is a system disk, not an SD card" ;;
    esac
done

# Sanity-check the size: an SD card for this image is between 1 GiB and 512 GiB. The
# uncompressed image size (from zstd, if it can tell) is printed for you to compare.
SIZE_BYTES="$(lsblk -bdno SIZE "$DEV")"
IMG_BYTES="$(zstd -l "$IMAGE" 2>/dev/null | awk 'NR==2 {print $5, $6}' | head -1 || true)"
echo "Image : $IMAGE"
echo "Device: $DEV"
lsblk -o NAME,SIZE,TYPE,RM,MODEL,MOUNTPOINTS "$DEV"
if [ "$SIZE_BYTES" -lt $((1024 * 1024 * 1024)) ]; then
    die "$DEV is smaller than 1 GiB. Not an SD card for this image"
fi
if [ "$SIZE_BYTES" -gt $((512 * 1024 * 1024 * 1024)) ]; then
    die "$DEV is larger than 512 GiB. That is probably not the SD card"
fi
[ -n "$IMG_BYTES" ] && echo "Uncompressed image size (from zstd): $IMG_BYTES"

if [ "$DRY_RUN" -eq 1 ]; then
    echo "Dry run: all checks passed. Nothing was written."
    exit 0
fi

echo
echo "This will ERASE everything on $DEV."
read -r -p "Type the device path again to confirm: " ANSWER
[ "$ANSWER" = "$DEV" ] || die "confirmation did not match. Nothing was written"

# Unmount every partition of the card, so nothing is using it while we write.
for part in $(lsblk -nro PATH,TYPE "$DEV" | awk '$2 == "part" {print $1}'); do
    if mountpoint -q "$(lsblk -no MOUNTPOINT "$part" | head -1)" 2>/dev/null; then
        sudo umount "$part"
    fi
done

echo "Writing. This takes a few minutes."
zstdcat "$IMAGE" | sudo dd of="$DEV" bs=1M conv=fsync status=progress
sync

echo
echo "Done. Remove the card, set the boot switches to 0011 (SD card), insert it and power on."
echo "At the U-Boot prompt, check:  printenv fdtfile mcore_clk"
echo "Expected: imx8mp-evk-rpmsg-pcie.dtb and clk_ignore_unused pd_ignore_unused"
