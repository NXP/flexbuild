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

# Install the i.MX audio stack into the rootfs: NXP ALSA UCM profiles plus
# system-wide PipeWire/WirePlumber units. Only called for CONFIG_PLATFORM_IMX
# (see install_files_to_rootfs); Layerscape images are headless and skip it.
install_imx_audio_stack() {
    local ROOTDIR="$1"

    log "Installing i.MX audio stack (PipeWire + WirePlumber + NXP ALSA UCM)"

    # NXP i.MX ALSA UCM profiles. These mirror the files the Yocto meta-imx
    # alsa-ucm-conf bbappend adds on top of upstream alsa-ucm-conf. They let
    # WirePlumber/PipeWire select the audio device by card NAME
    # (PlaybackPCM "hw:${CardId}") instead of a fixed card index, so playback
    # is routed to the real codec regardless of ALSA card enumeration order
    # (for example when a bt-sco card registers before the onboard codec).
    # Installed under /usr/share/alsa/ucm2 as an overlay on the stock
    # alsa-ucm-conf package; only NXP-added files are shipped so upstream
    # profiles are left untouched.
    if [ -d "$FBDIR"/src/system/alsa_ucm/ucm2 ]; then
        mkdir -p "$ROOTDIR"/usr/share/alsa/ucm2
        cp -a "$FBDIR"/src/system/alsa_ucm/ucm2/. "$ROOTDIR"/usr/share/alsa/ucm2/
        find "$ROOTDIR"/usr/share/alsa/ucm2/NXP "$ROOTDIR"/usr/share/alsa/ucm2/conf.d \
            -type f -name '*.conf' -exec chmod 0644 {} + 2>/dev/null || true
    fi

    # System-wide PipeWire + WirePlumber.
    #
    # The Debian pipewire packages only ship *per-user* systemd units that
    # carry "ConditionUser=!root", so they never start for the root session.
    # flexbuild runs the graphical session (weston) as root and does not keep
    # a lingering per-user systemd session, so with the stock units nothing
    # starts PipeWire at boot and gplay/alsasink falls back to the raw ALSA
    # default (hw:0,0). The Yocto image instead runs PipeWire system-wide under
    # a dedicated "pipewire" user; replicate that here by installing
    # system-scope units (ExecStart uses "wireplumber -p main-systemwide") and
    # enabling them. Together with the NXP UCM profiles above this makes
    # WirePlumber pick the onboard codec by card name, independent of the ALSA
    # card index.
    install -D -m 644 "$FBDIR"/src/system/pipewire/pipewire.service       "$ROOTDIR"/usr/lib/systemd/system/pipewire.service
    install -D -m 644 "$FBDIR"/src/system/pipewire/pipewire.socket        "$ROOTDIR"/usr/lib/systemd/system/pipewire.socket
    install -D -m 644 "$FBDIR"/src/system/pipewire/wireplumber.service    "$ROOTDIR"/usr/lib/systemd/system/wireplumber.service
    install -D -m 644 "$FBDIR"/src/system/pipewire/pipewire-pulse.service "$ROOTDIR"/usr/lib/systemd/system/pipewire-pulse.service
    install -D -m 644 "$FBDIR"/src/system/pipewire/pipewire-pulse.socket  "$ROOTDIR"/usr/lib/systemd/system/pipewire-pulse.socket

    # Dedicated system user for the daemons (matches the Yocto sysusers entry).
    chroot "$ROOTDIR" /usr/bin/env LC_ALL=C LANG=C /bin/bash -c '
        getent group pipewire >/dev/null || groupadd --system pipewire
        getent passwd pipewire >/dev/null || \
            useradd --system -g pipewire -G audio,video \
                    -d / -s /usr/sbin/nologin \
                    -c "PipeWire multimedia daemon" pipewire
    ' || true

    # Statically enable the system-wide units (symlink the [Install] wants so
    # it works without a running systemd in the build context).
    mkdir -p "$ROOTDIR"/etc/systemd/system/default.target.wants \
             "$ROOTDIR"/etc/systemd/system/sockets.target.wants \
             "$ROOTDIR"/etc/systemd/system/pipewire.service.wants \
             "$ROOTDIR"/etc/systemd/user
    ln -sf /usr/lib/systemd/system/pipewire.service \
        "$ROOTDIR"/etc/systemd/system/default.target.wants/pipewire.service
    ln -sf /usr/lib/systemd/system/pipewire.socket \
        "$ROOTDIR"/etc/systemd/system/sockets.target.wants/pipewire.socket
    ln -sf /usr/lib/systemd/system/pipewire-pulse.socket \
        "$ROOTDIR"/etc/systemd/system/sockets.target.wants/pipewire-pulse.socket
    ln -sf /usr/lib/systemd/system/wireplumber.service \
        "$ROOTDIR"/etc/systemd/system/pipewire.service.wants/wireplumber.service
    ln -sf /usr/lib/systemd/system/pipewire-pulse.service \
        "$ROOTDIR"/etc/systemd/system/pipewire.service.wants/pipewire-pulse.service
    # Provide the session-manager alias that pipewire-pulse.service wants.
    ln -sf /usr/lib/systemd/system/wireplumber.service \
        "$ROOTDIR"/usr/lib/systemd/system/pipewire-session-manager.service

    # Mask the stock per-user units so a stray user session does not start a
    # second, conflicting PipeWire instance alongside the system-wide one.
    for _u in pipewire.service pipewire.socket pipewire-pulse.service \
              pipewire-pulse.socket wireplumber.service; do
        ln -sf /dev/null "$ROOTDIR"/etc/systemd/user/"$_u"
    done
}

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
    install -D -m 755 "$FBDIR"/src/system/setup-nxp-debpkgs.sh  "$ROOTDIR"/usr/bin/setup-nxp-debpkgs.sh
    install -D -m 644 "$FBDIR"/src/system/80-wired.network      "$ROOTDIR"/usr/lib/systemd/network/80-wired.network

    # DNS resolver setup for a systemd-networkd image WITHOUT systemd-resolved.
    # networkd runs DHCP and records the DHCP-provided DNS servers in its lease
    # files (/run/systemd/netif/leases/<ifindex>: DNS=..., DOMAINNAME=...), but
    # with no resolved nothing turns those into /etc/resolv.conf. gen-resolv-conf
    # reads the leases and writes /etc/resolv.conf; its .path unit re-runs it on
    # every DHCP bind/renew so DNS always tracks the current network. This
    # mirrors how the Yocto image relies on its network manager (connman) to own
    # resolv.conf instead of shipping a static copy.
    install -D -m 755 "$FBDIR"/src/system/gen-resolv-conf.sh      "$ROOTDIR"/usr/bin/gen-resolv-conf.sh
    install -D -m 644 "$FBDIR"/src/system/gen-resolv-conf.service "$ROOTDIR"/lib/systemd/system/gen-resolv-conf.service
    install -D -m 644 "$FBDIR"/src/system/gen-resolv-conf.path    "$ROOTDIR"/lib/systemd/system/gen-resolv-conf.path
    mkdir -p "$ROOTDIR"/etc/systemd/system/multi-user.target.wants
    ln -sf /lib/systemd/system/gen-resolv-conf.path \
        "$ROOTDIR"/etc/systemd/system/multi-user.target.wants/gen-resolv-conf.path
    ln -sf /lib/systemd/system/gen-resolv-conf.service \
        "$ROOTDIR"/etc/systemd/system/multi-user.target.wants/gen-resolv-conf.service

    install -D -m 755 "$FBDIR"/src/system/debian-post-install-pkg "$ROOTDIR"/usr/bin/
    install -D -m 755 "$FBDIR"/src/system/chromium-webgl          "$ROOTDIR"/usr/bin/
    install -D -m 755 "$FBDIR"/src/system/auto_dhcp.sh            "$ROOTDIR"/usr/bin/
    install -D -m 644 "$FBDIR"/src/system/51-bluez-imx.conf       "$ROOTDIR"/usr/share/wireplumber/wireplumber.conf.d/
    install -D -m 644 "$FBDIR"/src/system/80-disable-logind.conf  "$ROOTDIR"/usr/share/wireplumber/wireplumber.conf.d/
    install -D -m 644 "$FBDIR"/configs/debian/extra_packages_list "$ROOTDIR"/etc/

    # NXP i.MX audio stack (PipeWire + WirePlumber + NXP ALSA UCM profiles).
    #
    # Only i.MX platforms ship a graphical/multimedia stack and need audio
    # routing; Layerscape platforms are headless and have no onboard audio
    # codec, so this whole block is gated on CONFIG_PLATFORM_IMX. The CONFIG_*
    # variables are exported by the top-level Makefile ("export $(CONFIG_VARS)")
    # and inherited here through tools/distro_debian.
    if [ "${CONFIG_PLATFORM_IMX:-}" = "y" ]; then
        install_imx_audio_stack "$ROOTDIR"
    fi

    # First-boot (run once) and every-boot systemd services plus their scripts.
    install -D -m 644 "$FBDIR"/src/system/nxp-firstboot.service "$ROOTDIR"/lib/systemd/system/nxp-firstboot.service
    install -D -m 644 "$FBDIR"/src/system/nxp-everyboot.service "$ROOTDIR"/lib/systemd/system/nxp-everyboot.service
    install -D -m 755 "$FBDIR"/src/system/nxp-firstboot.sh      "$ROOTDIR"/usr/bin/nxp-firstboot.sh
    install -D -m 755 "$FBDIR"/src/system/nxp-everyboot.sh      "$ROOTDIR"/usr/bin/nxp-everyboot.sh
    # Drop-in directories: any file placed under src/system/{firstboot,everyboot}.d
    # is automatically installed into the rootfs and run by the dispatcher
    # scripts above (lexical order). Just drop a new script into these source
    # directories and it will be picked up here without editing this file.
    mkdir -p "$ROOTDIR"/etc/nxp/firstboot.d "$ROOTDIR"/etc/nxp/everyboot.d
    for f in "$FBDIR"/src/system/firstboot.d/*; do
        [ -f "$f" ] || continue
        install -D -m 755 "$f" "$ROOTDIR"/etc/nxp/firstboot.d/"$(basename "$f")"
    done
    for f in "$FBDIR"/src/system/everyboot.d/*; do
        [ -f "$f" ] || continue
        install -D -m 755 "$f" "$ROOTDIR"/etc/nxp/everyboot.d/"$(basename "$f")"
    done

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

    # ---------------------------------------------------------------------
    # Generic (board-independent) rootfs configuration.
    #
    # This logic was previously implemented as generic_rootfs_setup() in
    # src/system/distroplatcfg and executed later in the target context
    # (inside chroot at host build time, or natively on the board). It is
    # now applied here, host-side, right after the system files are staged.
    #
    # File-based tweaks operate directly on paths under $ROOTDIR. Operations
    # that require a live target context (user/group creation, password
    # changes, locale generation) are run through "chroot $ROOTDIR" so they
    # act on the target rootfs, not the host. All operations are idempotent
    # / guarded.
    # ---------------------------------------------------------------------
    log "Applying generic rootfs configuration"

    # Create missing directories
    mkdir -p "$ROOTDIR"/usr/local/bin \
             "$ROOTDIR"/etc/udev/rules.d \
             "$ROOTDIR"/etc/modprobe.d \
             "$ROOTDIR"/etc/systemd/system/multi-user.target.wants \
             "$ROOTDIR"/etc/systemd/system/graphical.target.wants \
             "$ROOTDIR"/etc/systemd/system/local-fs.target.wants

    # User and group setup (needs the target context: run via chroot)
    chroot "$ROOTDIR" /usr/bin/env LC_ALL=C LANG=C /bin/bash -c '
        id -u debian &>/dev/null || useradd -m -d /home/debian -s /bin/bash debian
        getent group wayland &>/dev/null || groupadd wayland
        usermod -aG sudo,input,video,wayland,render debian || true
        passwd --delete root >/dev/null || true
        passwd --delete debian >/dev/null || true
    ' || true

    # SSH configuration
    grep -q '^PermitRootLogin' "$ROOTDIR"/etc/ssh/sshd_config 2>/dev/null || \
        echo "PermitRootLogin yes" >> "$ROOTDIR"/etc/ssh/sshd_config
    grep -q '^PermitEmptyPasswords' "$ROOTDIR"/etc/ssh/sshd_config 2>/dev/null || \
        echo "PermitEmptyPasswords yes" >> "$ROOTDIR"/etc/ssh/sshd_config

    # Do not accept the client's forwarded locale variables. Debian's default
    # sshd_config ships "AcceptEnv LANG LC_*", so an interactive SSH login
    # imports the caller's LANG/LC_* into the session. If the client forwards a
    # locale that is not generated in this rootfs (only en_US.UTF-8 and C.UTF-8
    # exist, see the locale-gen step below), locale-aware clients such as the
    # xterm splash used by the *_edge_studio launchers fail to initialize the
    # locale and abort with "fatal IO error 11". Disabling AcceptEnv keeps the
    # session on the rootfs default locale for every SSH-launched app.
    sed -i -e 's/^\([[:space:]]*AcceptEnv[[:space:]].*\)/#\1/' "$ROOTDIR"/etc/ssh/sshd_config

    # systemd service symlinks
    ln -sf /lib/systemd/system/boot.mount \
        "$ROOTDIR"/etc/systemd/system/local-fs.target.wants/boot.mount

    # Enable first-boot and every-boot services (symlink into multi-user.target.wants)
    ln -sf /lib/systemd/system/nxp-firstboot.service \
        "$ROOTDIR"/etc/systemd/system/multi-user.target.wants/nxp-firstboot.service
    ln -sf /lib/systemd/system/nxp-everyboot.service \
        "$ROOTDIR"/etc/systemd/system/multi-user.target.wants/nxp-everyboot.service

    # Permanently disable Debian's background apt jobs. The apt-daily and
    # apt-daily-upgrade timers/services run apt-get in the background after boot
    # and can grab the dpkg frontend lock while our own package installation
    # (debian-post-install-pkg) is running, making it fail with
    # "Could not get lock /var/lib/dpkg/lock-frontend". Mask these units in the
    # image so they never start. Masking (symlink to /dev/null) is stronger than
    # disable and cannot be re-enabled by dependency pulls. Done via file-based
    # symlinks so it works even when systemd is not running in the build context.
    for _u in apt-daily.timer apt-daily-upgrade.timer apt-daily.service apt-daily-upgrade.service; do
        ln -sf /dev/null "$ROOTDIR"/etc/systemd/system/"$_u"
    done


    # Symlinks and firmware
    ln -sf /sbin/init "$ROOTDIR"/init

    # Locale setup (needs the target context: run via chroot)
    sed -i -e "s/.*en_US.UTF-8.*/en_US.UTF-8 UTF-8/" "$ROOTDIR"/etc/locale.gen 2>/dev/null || true
    chroot "$ROOTDIR" /usr/bin/env LC_ALL=C LANG=C /bin/bash -c '
        /usr/sbin/locale-gen >/dev/null 2>&1 || true
        /usr/sbin/update-locale LANG=en_US.UTF-8 || true
    ' || true

    # Environment settings
    grep -q '^QT_QPA_PLATFORM=' "$ROOTDIR"/etc/environment 2>/dev/null || \
        echo 'QT_QPA_PLATFORM=wayland' >> "$ROOTDIR"/etc/environment

    # Force Qt Quick software rendering backend. The Vivante GPU EGL/GLES
    # hardware context fails (EGL error 3004) when weston runs with the G2D
    # renderer, so Qt6 QML apps (e.g. gopoint) cannot create a hardware GL
    # scenegraph and abort. The software backend renders reliably.
    grep -q '^QT_QUICK_BACKEND=' "$ROOTDIR"/etc/environment 2>/dev/null || \
        echo 'QT_QUICK_BACKEND=software' >> "$ROOTDIR"/etc/environment

    # Wayland display environment.
    #
    # Do NOT put DISPLAY or WAYLAND_DISPLAY in /etc/environment: those values
    # are imported (via pam_env) into the weston system service's own process
    # environment. Weston's backend auto-detection then sees WAYLAND_DISPLAY
    # (selects the nested wayland backend) or DISPLAY (selects the x11 backend)
    # and tries to load wayland-backend.so / x11-backend.so, which are not
    # shipped in this image (only drm-backend.so is). The result is
    # "failed to create compositor backend" and weston never starts.
    #
    # Instead export WAYLAND_DISPLAY for interactive login sessions only, via a
    # profile.d snippet, and only when the compositor's global socket actually
    # exists. This matches the Yocto meta-freescale weston-init behaviour.
    install -D -m 644 "$FBDIR"/src/system/weston/weston-socket.sh \
        "$ROOTDIR"/etc/profile.d/weston-socket.sh

    # Other system settings
    grep -q '^/usr/lib$' "$ROOTDIR"/etc/ld.so.conf.d/01-sdk.conf 2>/dev/null || \
        printf "/usr/lib\n" >> "$ROOTDIR"/etc/ld.so.conf.d/01-sdk.conf
}

# Entry point
ROOTFS_DIR="${1:-}"

: "${FBDIR:?FBDIR must be set when running debian_post_config.sh}"
[ -n "$ROOTFS_DIR" ] || { echo "[ERROR] Usage: debian_post_config.sh <ROOTFS_DIR>"; exit 1; }
[ -d "$ROOTFS_DIR" ] || { echo "[ERROR] Rootfs directory $ROOTFS_DIR not found"; exit 1; }

install_files_to_rootfs "$ROOTFS_DIR"

