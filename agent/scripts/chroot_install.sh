#!/bin/bash
set -euo pipefail
RFSDIR=$(ls -d ${FS_ROOT}/build_lsdk*/rfs/rootfs_${DISTRIB_VERSION}_debian_${MACHINE} 2>/dev/null | head -1 || true)
[ -z "$RFSDIR" ] && { echo "[ERROR] rootfs not found for board ${MACHINE} under ${FS_ROOT}/build_lsdk*/rfs/"; exit 1; }
echo "[INFO] RFSDIR=$RFSDIR"
trap 'echo "[CLEANUP] unmounting..."; \
      umount $RFSDIR/dev/pts $RFSDIR/dev $RFSDIR/sys $RFSDIR/proc 2>/dev/null || true' EXIT
mount --bind /proc    $RFSDIR/proc
mount --bind /sys     $RFSDIR/sys
mount --bind /dev     $RFSDIR/dev
mount --bind /dev/pts $RFSDIR/dev/pts
cp --remove-destination /etc/resolv.conf $RFSDIR/etc/resolv.conf
PKG=$(printf '%s' "${PKG:-}" | tr ',' ' ' | xargs)
if [ "${PKG,,}" = "none" ]; then
    PKG=""
fi

if [ -n "$PKG" ]; then
    echo "[INFO] Installing packages: $PKG"
    chroot "$RFSDIR" apt-get update
    read -r -a _pkgs <<< "$PKG"
    chroot "$RFSDIR" apt-get install -y "${_pkgs[@]}"
    chroot "$RFSDIR" apt-get clean
    chroot "$RFSDIR" rm -rf /var/lib/apt/lists/*
else
    echo "[INFO] PKG is empty; skipping apt install"
fi
echo "[OK] chroot install done"