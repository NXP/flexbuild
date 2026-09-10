#!/bin/bash
# debian_post_config.sh <ROOTFS_DIR>
#
# Host-side file staging for a freshly built Debian rootfs. Runs on the host
# machine (not inside the target) right after the base/runtime rootfs has been
# bootstrapped. It only copies the NXP-provided system files into <ROOTFS_DIR>;
# it does NOT apply any platform configuration.
#
# The actual platform configuration is done later by src/system/distroplatcfg:
#   - runtime rootfs: through chroot during the 'make packrfs' stage (host);
#   - base rootfs:    directly on the board after all packages are installed.
#
# Requires FBDIR to point at the flexbuild source tree.



set +e

log() { echo "[INFO] $*"; }

install_files_to_rootfs() {
    local ROOTDIR="$1"

    log "Installing system files into rootfs: $ROOTDIR"

    mkdir -p "$ROOTDIR"/usr/local/bin \
             "$ROOTDIR"/lib/systemd/system \
             "$ROOTDIR"/etc/udev/rules.d \
             "$ROOTDIR"/etc/modprobe.d \
             "$ROOTDIR"/etc/systemd/system/multi-user.target.wants \
             "$ROOTDIR"/etc/systemd/system/graphical.target.wants \
             "$ROOTDIR"/etc/systemd/system/local-fs.target.wants \
             "$ROOTDIR"/usr/share/wireplumber/wireplumber.conf.d

    install -D -m 644 "$FBDIR"/src/system/boot.mount            "$ROOTDIR"/lib/systemd/system/boot.mount
    install -D -m 755 "$FBDIR"/tools/flex-installer             "$ROOTDIR"/usr/bin/flex-installer
    install -D -m 755 "$FBDIR"/tools/resizerfs                  "$ROOTDIR"/usr/bin/resizerfs
    install -D -m 644 "$FBDIR"/src/system/udev/udev-rules-*/*.rules "$ROOTDIR"/etc/udev/rules.d/
    install -D -m 755 "$FBDIR"/src/system/distroplatcfg         "$ROOTDIR"/usr/bin/distroplatcfg
    install -D -m 644 "$FBDIR"/src/system/blacklist.conf        "$ROOTDIR"/etc/modprobe.d/blacklist.conf
    install -D -m 644 "$FBDIR"/src/system/ts.conf               "$ROOTDIR"/etc/ts.conf.bak
    install -D -m 755 "$FBDIR"/src/system/board_id.sh           "$ROOTDIR"/usr/bin/board_id.sh
    install -D -m 755 "$FBDIR"/src/system/enable_swap           "$ROOTDIR"/usr/bin/enable_swap
    install -D -m 644 "$FBDIR"/src/system/80-wired.network      "$ROOTDIR"/usr/lib/systemd/network/80-wired.network
    install -D -m 755 "$FBDIR"/src/system/debian-post-install-pkg "$ROOTDIR"/usr/bin/
    install -D -m 644 "$FBDIR"/src/system/51-bluez-imx.conf       "$ROOTDIR"/usr/share/wireplumber/wireplumber.conf.d/
    install -D -m 644 "$FBDIR"/src/system/80-disable-logind.conf  "$ROOTDIR"/usr/share/wireplumber/wireplumber.conf.d/
    install -D -m 644 "$FBDIR"/configs/debian/extra_packages_list "$ROOTDIR"/etc/

    # Default hostname; native mode later overrides it with the detected
    # board id via hostnamectl in board_specific_setup (distroplatcfg).
    echo "localhost" > "$ROOTDIR"/etc/hostname

    # Stage only the base weston.ini as a fallback. The board-specific
    # weston.ini is generated later by distroplatcfg (write_weston_ini),
    # which injects the few per-board settings into a single template - the
    # same approach as the Yocto meta-freescale weston-init.bbappend. The old
    # scheme copied seven near-identical weston.ini.<board> files here and
    # picked one at runtime with "ln -sf"; those copies are no longer needed.
    mkdir -p "$ROOTDIR"/etc/xdg/weston
    cp -f "$FBDIR"/src/system/weston/weston.ini "$ROOTDIR"/etc/xdg/weston/

    printf "%s %s (optimized with NXP-specific hardware acceleration)\n" \
        "NXP Debian Linux SDK" "${DISTRIB_VERSION:-lsdk2606}" >> "$ROOTDIR"/etc/issue

    # MOTD help text and NTP fallback servers
    mkdir -p "$ROOTDIR"/etc/update-motd.d
    {
      echo " * Support:   https://www.nxp.com/support"
      echo " * Licensing: https://lsdk.github.io/eula"
    } > "$ROOTDIR"/etc/update-motd.d/20-help-text
    grep -q 'time1.google.com' "$ROOTDIR"/etc/systemd/timesyncd.conf 2>/dev/null || \
        printf "FallbackNTP=time1.google.com time2.google.com time3.google.com time4.google.com ntp.aliyun.com ntp.tencent.com\n" >> "$ROOTDIR"/etc/systemd/timesyncd.conf
}

# Entry point
ROOTFS_DIR="${1:-}"

: "${FBDIR:?FBDIR must be set when running debian_post_config.sh}"
[ -n "$ROOTFS_DIR" ] || { echo "[ERROR] Usage: debian_post_config.sh <ROOTFS_DIR>"; exit 1; }
[ -d "$ROOTFS_DIR" ] || { echo "[ERROR] Rootfs directory $ROOTFS_DIR not found"; exit 1; }

install_files_to_rootfs "$ROOTFS_DIR"

