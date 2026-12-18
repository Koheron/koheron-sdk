#!/usr/bin/env bash
set -Eeuo pipefail
IFS=$'\n\t'

# --- Args (same order as your Make target; root_tar_path kept for argv shape) ---
tmp_project_path=$1
os_path=$2
tmp_os_path=$3
root_tar_path=$4          # (unused here; base comes from BASE_ROOTFS_TAR)
overlay_tar=$5
qemu_path=${6:-/usr/bin/qemu-arm-static}
release_name=$7
boot_bin=${8:-boot.bin}

image="$tmp_project_path/${release_name}.img"
size=1024

# Default boot partition sizing (start offset preserved at 4 MiB)
boot_part_start_mib=4
boot_part_min_size_mib=12   # matches former fixed 4MB-16MB layout
boot_part_margin_bytes=$((8 * 1024 * 1024)) # ensure room for filesystem slack

# Detect zynqmp builds (generate bootmp.bin alongside boot.bin) to trigger
# dynamic boot partition sizing. Legacy zynq images retain the previous 12 MiB
# partition to avoid unnecessary diffs when artifacts still fit comfortably.
boot_part_required_mib=$boot_part_min_size_mib
if [ -f "$tmp_os_path/bootmp.bin" ]; then
  boot_part_required_bytes=0
  for artifact in "$tmp_os_path/boot.bin" "$tmp_os_path/kernel.itb"; do
    if [ -f "$artifact" ]; then
      artifact_size_bytes=$(stat -c%s "$artifact")
      boot_part_required_bytes=$((boot_part_required_bytes + artifact_size_bytes))
    fi
  done
  boot_part_required_bytes=$((boot_part_required_bytes + boot_part_margin_bytes))

  boot_part_required_mib=$(((boot_part_required_bytes + 1024 * 1024 - 1) / (1024 * 1024)))
  if [ "$boot_part_required_mib" -lt "$boot_part_min_size_mib" ]; then
    boot_part_required_mib=$boot_part_min_size_mib
  fi
fi
boot_part_end_mib=$((boot_part_start_mib + boot_part_required_mib))

# --- Required: fully-configured base rootfs cache (post-chroot, pre-overlay) ---
# Build it with build_base_rootfs_tar.sh first, then pass via env from Make:
#   env BASE_ROOTFS_TAR=".../.cache/base-rootfs-<mode>.tgz"
BASE_ROOTFS_TAR="${BASE_ROOTFS_TAR:?BASE_ROOTFS_TAR must be set (run: make base-rootfs)}"
EXTLINUX_CONF="${EXTLINUX_CONF:?EXTLINUX_CONF must be set}"

# Check inputs before overwriting the loose image or attaching a loop device.
for input in "$BASE_ROOTFS_TAR" "$overlay_tar" "$qemu_path" \
  "$tmp_os_path/$boot_bin" "$tmp_os_path/kernel.itb" "$EXTLINUX_CONF" \
  "$tmp_project_path/manifest-${release_name}.txt" \
  "$os_path/config/nginx.conf" "$os_path/config/nginx-server.conf" \
  "$os_path/systemd/nginx.service" "$os_path/scripts/finalize_rootfs.sh"; do
  if [ ! -f "$input" ] || [ ! -r "$input" ] || [ ! -s "$input" ]; then
    echo "Missing, unreadable or empty required input: $input" >&2
    exit 1
  fi
done
case "$(basename "$qemu_path")" in
  qemu-arm-static|qemu-aarch64-static) ;;
  *) echo "Unexpected QEMU helper: $qemu_path" >&2; exit 1 ;;
esac

passwd=changeme
timezone=Europe/Paris

# --- robust cleanup & ownership on any exit (success, error, Ctrl-C) ---
device=""            # will be set later by losetup
boot_dir=""          # set by mktemp
root_dir=""          # set by mktemp
package_dir=""       # fresh ZIP staging directory, on the output filesystem

unmount_chroot() {
  local failed=0 mount_path
  if [ -n "$root_dir" ]; then
    for mount_path in "$root_dir/run" "$root_dir/dev" "$root_dir/sys" "$root_dir/proc"; do
      if mountpoint -q "$mount_path"; then
        if ! umount -R "$mount_path"; then
          echo "[cleanup] Could not unmount $mount_path" >&2
          failed=1
        fi
      fi
    done
  fi
  return "$failed"
}

cleanup() {
  # preserve original exit code
  rc=$?
  set +e

  # A failed post-overlay chroot can leave these bind mounts below root_dir.
  # Unmount them before the root filesystem so the loop device can detach.
  mounts_remain=0
  unmount_chroot || { mounts_remain=1; [ "$rc" -ne 0 ] || rc=1; }

  # Unmount filesystems if mounted
  for mount_path in "$boot_dir" "$root_dir"; do
    if [ -n "$mount_path" ] && mountpoint -q "$mount_path"; then
      if ! umount "$mount_path"; then
        echo "[cleanup] Could not unmount $mount_path" >&2
        mounts_remain=1
        [ "$rc" -ne 0 ] || rc=1
      fi
    fi
  done

  # Keep the loop attached if unmounting failed so it can be recovered safely.
  if [ -n "$device" ]; then
    if [ "$mounts_remain" -eq 0 ]; then
      losetup -d "$device" || { [ "$rc" -ne 0 ] || rc=1; }
    else
      echo "[cleanup] Mounts remain; keeping $device attached" >&2
    fi
  fi

  # Remove temp dirs
  [ -n "$boot_dir" ] && rmdir "$boot_dir" 2>/dev/null || true
  [ -n "$root_dir" ] && rmdir "$root_dir" 2>/dev/null || true
  if [ -n "$package_dir" ]; then
    # This directory contains only packaging outputs, including any scratch
    # files left by an interrupted zip command. No filesystems are mounted here.
    rm -rf -- "$package_dir"
  fi

  # Make outputs owned by host user even on interruption
  if [ -n "${HOST_UID:-}" ] && [ -n "${HOST_GID:-}" ]; then
    chown "${HOST_UID}:${HOST_GID}" \
      "${tmp_project_path}/${release_name}.img" \
      "${tmp_project_path}/${release_name}.img.sha256" \
      "${tmp_project_path}/${release_name}.zip" \
      "${tmp_project_path}/manifest-${release_name}.txt" \
      2>/dev/null || true
    chown -R "${HOST_UID}:${HOST_GID}" \
      "${tmp_os_path}" "${tmp_project_path}" \
      2>/dev/null || true
  fi

  exit $rc
}

# Fire cleanup on any exit and on Ctrl-C/TERM
trap 'cleanup' EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

# --- create raw image & loop device ---
dd if=/dev/zero of="$image" bs=1M count=0 seek="${size}"
device="$(losetup --find --show "$image")"

# NOTE: if your builder mounts /tmp as noexec, ensure Docker uses --tmpfs /tmp:exec
boot_dir=$(mktemp -d /tmp/BOOT.XXXXXXXXXX)
root_dir=$(mktemp -d /tmp/ROOT.XXXXXXXXXX)

# --- Create partitions ---
parted -s "$device" mklabel msdos
parted -s "$device" mkpart primary fat16 ${boot_part_start_mib}MB ${boot_part_end_mib}MB
parted -s "$device" mkpart primary ext4 ${boot_part_end_mib}MB 100%

partprobe "$device" || true
udevadm settle || true
sleep 0.3

[ -b "${device}p1" ] || { echo "No ${device}p1 found"; exit 1; }
[ -b "${device}p2" ] || { echo "No ${device}p2 found"; exit 1; }

boot_dev="/dev/$(lsblk -ln -o NAME -x NAME "$device" | sed '2!d')"
root_dev="/dev/$(lsblk -ln -o NAME -x NAME "$device" | sed '3!d')"

# --- Create file systems ---
mkfs.vfat -F 16 -n BOOT "$boot_dev"
mkfs.ext4 -F -L rootfs -O metadata_csum,64bit \
  -E lazy_itable_init=1,lazy_journal_init=1 "$root_dev"
tune2fs -m 0 -c 0 -i 6m "$root_dev"

# --- Mount file systems ---
mount "$boot_dev" "$boot_dir"
mount "$root_dev" "$root_dir"

# --- Copy fully-configured base rootfs (from cache) ---
[ -s "$BASE_ROOTFS_TAR" ] || { echo "Missing base rootfs cache: $BASE_ROOTFS_TAR" >&2; exit 1; }
tar -xzf "$BASE_ROOTFS_TAR" -C "$root_dir"
chown 0:0 "$root_dir"

# Sanity: ensure /etc & /usr/bin are directories
mkdir -p "$root_dir/etc" "$root_dir/usr/bin"

# --- Boot partition content (extlinux) ---
mountpoint -q "$boot_dir" || { echo "Boot partition not mounted"; exit 1; }
mkdir -p "$boot_dir/extlinux"

# Copy boot artifacts
cp "$tmp_os_path/$boot_bin" "$boot_dir/boot.bin"
cp "$tmp_os_path/kernel.itb" "$boot_dir"

ROOTUUID=$(blkid -s PARTUUID -o value "$root_dev")
BOOTUUID=$(blkid -s PARTUUID -o value "$boot_dev")

render_extlinux_conf() {
  local target="$1"
  local template="$2"
  env ROOTUUID="$ROOTUUID" \
      BOOTUUID="$BOOTUUID" \
      RELEASE_NAME="$release_name" \
      envsubst '${ROOTUUID} ${BOOTUUID} ${RELEASE_NAME}' \
      < "$template" > "$target"
}

extlinux_output="$boot_dir/extlinux/extlinux.conf"
render_extlinux_conf "$extlinux_output" "$EXTLINUX_CONF"

sync

# --- Early essentials inside rootfs for any post-overlay chroot ---
install -D -m0644 /etc/resolv.conf "$root_dir/etc/resolv.conf"
install -D -m0755 "$qemu_path"     "$root_dir/usr/bin/$(basename "$qemu_path")"

# --- fstab (PARTUUID-based) generated outside chroot, always fresh ---
cat > "$root_dir/etc/fstab" <<EOF_FSTAB
# <fs>                    <mount>  <type>  <opts>                                                  <dump> <pass>
PARTUUID=${ROOTUUID}      /        ext4    defaults,noatime,lazytime,commit=30,errors=remount-ro   0      1
PARTUUID=${BOOTUUID}      /boot    vfat    ro,noatime,umask=022                                    0      0
tmpfs                     /tmp     tmpfs   mode=1777,nosuid,nodev                                  0      0
tmpfs                     /var/log tmpfs   size=16M,mode=0755,nosuid,nodev,noexec                  0      0
EOF_FSTAB

# --- Apply prebuilt overlay ---
tar -C "$root_dir" -xf "$overlay_tar"

# Ensure overlay script is executable if present
[ -e "$root_dir/usr/local/sbin/grow-rootfs-once" ] && chmod 0755 "$root_dir/usr/local/sbin/grow-rootfs-once"

# Runtime/log/state dirs that may live on tmpfs at boot
install -d -m0755 "$root_dir/var/log/nginx"
install -d -m0755 "$root_dir/run/koheron-api"
install -d -m0755 "$root_dir/var/lib/systemd/timesync"

# --- nginx/site config installed from repo (outside chroot) ---
install -d "$root_dir/etc/nginx" \
          "$root_dir/etc/nginx/sites-available" \
          "$root_dir/etc/nginx/sites-enabled"
install -m0644 "$os_path/config/nginx.conf" \
               "$root_dir/etc/nginx/nginx.conf"
install -m0644 "$os_path/config/nginx-server.conf" \
               "$root_dir/etc/nginx/sites-available/koheron.conf"
ln -sfn ../sites-available/koheron.conf \
        "$root_dir/etc/nginx/sites-enabled/koheron.conf"
rm -f "$root_dir/etc/nginx/sites-enabled/default"
install -D -m0644 "$os_path/systemd/nginx.service" \
                  "$root_dir/etc/systemd/system/nginx.service"

# --- (optional) post-overlay tasks inside chroot (via QEMU with binfmt for child processes) ---
if [ -f "$os_path/scripts/chroot_overlay.sh" ]; then
  # Minimal pseudo-fs mounts (short-lived, just for overlay tasks)
  mount -t proc proc "$root_dir/proc"
  mount --rbind /sys "$root_dir/sys"
  mount --make-rslave "$root_dir/sys"
  mount --rbind /dev "$root_dir/dev"
  mount --make-rslave "$root_dir/dev"
  mount --bind  /run  "$root_dir/run"  || true

  install -D -m0755 "$os_path/scripts/chroot_overlay.sh" "$root_dir/chroot_overlay.sh"
  chroot "$root_dir" "/usr/bin/$(basename "$qemu_path")" /bin/bash -lc "/bin/bash /chroot_overlay.sh"

  unmount_chroot
fi

# Reset identity even when an older base-rootfs cache is reused.
bash "$os_path/scripts/finalize_rootfs.sh" "$root_dir" "$(basename "$qemu_path")"

# --- Unmount file systems ---
umount "$boot_dir"
umount "$root_dir"

# --- shrink rootfs to minimum, leave 32 MiB cushion, resize p2, truncate image, refresh loop ---

# accept e2fsck rc 0/1 ("fixed") as success
fsck_ok_once() {
  set +e
  e2fsck -p -f "$root_dev"
  rc=$?; set -e
  case "$rc" in 0|1) return 0 ;; *) echo "e2fsck error (rc=$rc)" >&2; exit "$rc" ;; esac
}

# log original image size
orig_img_bytes=$(stat -c%s "$image" 2>/dev/null || wc -c <"$image")
echo "[shrink] original image: $(numfmt --to=iec --suffix=B "$orig_img_bytes" 2>/dev/null || echo ${orig_img_bytes}B)"

# 1) fsck -> shrink to minimum -> fsck again
fsck_ok_once
resize2fs -f -M "$root_dev"
fsck_ok_once

# 2) gather geometry
eval "$(parted -sm "$device" unit s print | awk -F: '/^2:/{gsub(/s/,"",$2); printf "p2_start=%d;\n", $2+0}')"
blkcnt=$(tune2fs -l "$root_dev" | awk -F': *' '/Block count:/ {print $2}')
blksz=$(tune2fs -l "$root_dev" | awk -F': *' '/Block size:/  {print $2}')
root_bytes=$(( blkcnt * blksz ))

# 3) compute new p2 size (1 MiB align + 32 MiB cushion)
align=2048                 # sectors per MiB (512B sectors)
cushion_mib=32
cushion_sectors=$(( cushion_mib * align ))
need_sectors=$(( (root_bytes + 511) / 512 ))
new_p2_sectors=$(( ( (need_sectors + align - 1) / align ) * align ))
new_p2_sectors=$(( new_p2_sectors + cushion_sectors ))
new_p2_sectors=$(( ( (new_p2_sectors + align - 1) / align ) * align ))
new_p2_end=$(( p2_start + new_p2_sectors - 1 ))

echo "[shrink] fs(min): $(numfmt --to=iec --suffix=B "$root_bytes" 2>/dev/null || echo ${root_bytes}B)"
echo "[shrink] cushion: ${cushion_mib} MiB"
echo "[shrink] p2 -> start=${p2_start} end=${new_p2_end} sectors=${new_p2_sectors} ($(numfmt --to=iec --suffix=B $((new_p2_sectors*512)) 2>/dev/null || echo $((new_p2_sectors*512))B))"

# 4) shrink partition 2 (quiet; don't ask kernel to reread here)
if command -v sfdisk >/dev/null 2>&1; then
  echo ",${new_p2_sectors}" | sfdisk --no-reread -q -N 2 "$device" >/dev/null 2>&1 || true
else
  echo "[shrink] sfdisk not found; falling back to parted"
  parted -s "$device" unit s resizepart 2 "${new_p2_end}" >/dev/null 2>&1 || true
fi

# Check the on-disk partition table before truncating the image. A resize
# command can fail while the script is still able to create a ZIP archive.
current_end=$(parted -sm "$device" unit s print | awk -F: '/^2:/{gsub(/s/,"",$3); print $3+0}')
if [ -z "$current_end" ] || [ "$current_end" -ne "$new_p2_end" ]; then
  echo "[shrink] ERROR: p2 end mismatch (${current_end:-missing} != $new_p2_end); keeping the untruncated image" >&2
  exit 1
fi

# 5) truncate the image to the end of p2
new_img_bytes=$(( (new_p2_end + 1) * 512 ))
truncate -s "$new_img_bytes" "$image"
saved=$(( orig_img_bytes - new_img_bytes ))
echo "[shrink] new image: $(numfmt --to=iec --suffix=B "$new_img_bytes" 2>/dev/null || echo ${new_img_bytes}B)  (saved $(numfmt --to=iec --suffix=B "$saved" 2>/dev/null || echo ${saved}B))"

# 6) refresh loop mapping so kernel sees new partition table (needed for zerofree)
blockdev --flushbufs "$device" 2>/dev/null || true
losetup -c "$device" 2>/dev/null || true

# recompute p1/p2 nodes after table change
boot_dev="/dev/$(lsblk -ln -o NAME -x NAME "$device" | sed '2!d')"
root_dev="/dev/$(lsblk -ln -o NAME -x NAME "$device" | sed '3!d')"

# Deleted files and blocks moved by resize2fs can leave nonzero free space.
# Clear only unallocated ext4 blocks while the filesystem is unmounted.
# Failure must stop the build rather than publish an incompletely cleaned image.
zerofree "$root_dev"

# Release the loop before publishing an archive. A detach failure must not
# replace a previously successful release ZIP.
if ! losetup -d "$device"; then
  echo "[cleanup] Could not detach $device; refusing to package" >&2
  exit 1
fi
device=""

# The partition cushion is outside the shrunken filesystem, so zerofree cannot
# reach it. Clear stale pre-shrink data there after detaching the loop, before
# calculating the checksum. Keep the partition geometry and growth margin.
root_end_bytes=$(( p2_start * 512 + root_bytes ))
dd if=/dev/zero of="$image" bs=1M \
  seek="$root_end_bytes" count="$(( new_img_bytes - root_end_bytes ))" \
  oflag=seek_bytes iflag=count_bytes conv=notrunc status=none

# --- package (sha + zip) ---
# Stage on the output filesystem so the final rename is atomic. Starting with
# a fresh archive also prevents zip from retaining obsolete entries.
package_dir=$(mktemp -d "$(cd "$tmp_project_path" && pwd)/.package.XXXXXXXXXX")
(
  set -Eeuo pipefail
  cd "$tmp_project_path"

  img="${release_name}.img"
  sha="${release_name}.img.sha256"
  manifest="manifest-${release_name}.txt"
  zipfile="${release_name}.zip"

  for f in "$img" "$manifest"; do
    [ -s "$f" ] || { echo "Missing required artifact: $f" >&2; exit 1; }
  done

  # Compute the checksum before zipping so the archive cannot capture
  # an empty or partially written .sha256 file.
  sha256sum -- "$img" > "$sha"

  # Favor a smaller download; compression runs only on the build host.
  zip -X -9 "$package_dir/$zipfile" "$img" "$manifest" "$sha"
  mv -f -- "$package_dir/$zipfile" "$zipfile"
)
