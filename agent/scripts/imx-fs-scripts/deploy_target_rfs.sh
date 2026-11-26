#!/bin/bash
# deploy_target_rfs.sh
#
# Full deployment from base rootfs to target rootfs:
#   1. Clone base rootfs -> target rootfs
#   2. Install Debian official runtime packages (apt-get)
#   3. Install NXP app debs + kernel module debs (dpkg)
#
# Usage:
#   FBDIR=/root/flexbuild MACHINE=imx8mpfrdm bash deploy_target_rfs.sh -s foundation ara2 graphics

set -euo pipefail

# ── Logging helpers ───────────────────────────────────────────────────────────
_info()  { echo -e "\e[1;32m[INFO ]\e[0m $*"; }
_warn()  { echo -e "\e[1;33m[WARN ]\e[0m $*"; }
_error() { echo -e "\e[1;31m[ERROR]\e[0m $*" >&2; }
_die()   { _error "$*"; exit 1; }

# ── Fixed version constants ───────────────────────────────────────────────────
readonly DISTRIB_VERSION="lsdk2612"

# ── Script directory (used to locate resolve_runtime_pkgs.py) ────────────────
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
RESOLVER="$SCRIPT_DIR/resolve_runtime_pkgs.py"

# ── Valid machine list (must match MACHINE_TO_CONFIG in resolve_runtime_pkgs.py) ─
VALID_MACHINES=(
    imx8mpevk
    imx8mpfrdm
    imx8mmevk
    imx8qmmek
    imx91evk
    imx91frdm
    imx91sfrdm
    imx93evk
    imx93frdm
    imx95-15x15-evk
    imx95-15x15-frdm
    imx95-19x19-evk
    imx95-19x19-frdm-pro
)

# ── Valid scenario list (universal across all machines) ───────────────────────
VALID_SCENARIOS=(
    foundation
    ara2
    graphics
    multimedia_audio_dsp
    video_vpu
    camera_isp
    ml_inference
    ml_demos
    security
    networking
    platform_test
    all_gopoint_demos
)

# ── Parse command-line arguments ──────────────────────────────────────────────
SCENARIOS=()
while [[ $# -gt 0 ]]; do
    case "$1" in
        -s)
            shift
            while [[ $# -gt 0 && "$1" != -* ]]; do
                SCENARIOS+=("$1")
                shift
            done
            ;;
        -h|--help)
            grep '^#' "$0" | sed 's/^# \?//'
            exit 0
            ;;
        *)
            _die "Unknown argument: $1"
            ;;
    esac
done

[[ ${#SCENARIOS[@]} -eq 0 ]] && _die "No scenarios specified. Use -s <scenario> [scenario ...]"

# ── Validate scenarios ────────────────────────────────────────────────────────
_invalid=()
for _s in "${SCENARIOS[@]}"; do
    _found=0
    for _v in "${VALID_SCENARIOS[@]}"; do
        [[ "$_s" == "$_v" ]] && { _found=1; break; }
    done
    [[ "$_found" -eq 0 ]] && _invalid+=("$_s")
done
if [[ ${#_invalid[@]} -gt 0 ]]; then
    _error "Invalid scenario(s): ${_invalid[*]}"
    _error "Valid scenarios: ${VALID_SCENARIOS[*]}"
    exit 1
fi

# ── Required environment variable check ──────────────────────────────────────
: "${FBDIR:?'FBDIR is not set. Usage: FBDIR=/root/flexbuild MACHINE=imx8mpfrdm bash deploy_target_rfs.sh -s foundation'}"
: "${MACHINE:?'MACHINE is not set. Usage: FBDIR=/root/flexbuild MACHINE=imx8mpfrdm bash deploy_target_rfs.sh -s foundation'}"

# ── Validate MACHINE ──────────────────────────────────────────────────────────
_machine_valid=0
for _v in "${VALID_MACHINES[@]}"; do
    [[ "$MACHINE" == "$_v" ]] && { _machine_valid=1; break; }
done
if [[ "$_machine_valid" -eq 0 ]]; then
    _error "Invalid MACHINE: '$MACHINE'"
    _error "Valid machines: ${VALID_MACHINES[*]}"
    exit 1
fi

# ── Derive path variables ─────────────────────────────────────────────────────
FBDIR="${FBDIR%/}"
FBOUTDIR="${FBDIR}/build_${DISTRIB_VERSION}"
BASERFSDIR="${FBOUTDIR}/rfs/rootfs_${DISTRIB_VERSION}_debian_base_arm64"
DESTRFSDIR="${FBOUTDIR}/rfs/rootfs_${DISTRIB_VERSION}_debian_${MACHINE}"
APP_DEB_DIR="${FBOUTDIR}/apps/apps_debian_${MACHINE}"
KMOD_DEB_DIR="${FBOUTDIR}/linux/modules/${MACHINE}"
DEB_STAGE="$DESTRFSDIR/tmp/nxp_apps_deb"

# ── Print configuration ───────────────────────────────────────────────────────
_info "===== deploy_target_rfs configuration ====="
_info "  FBDIR           : $FBDIR"
_info "  FBOUTDIR        : $FBOUTDIR"
_info "  DISTRIB_VERSION : $DISTRIB_VERSION"
_info "  MACHINE         : $MACHINE"
_info "  BASERFSDIR      : $BASERFSDIR"
_info "  DESTRFSDIR      : $DESTRFSDIR"
_info "  APP_DEB_DIR     : $APP_DEB_DIR"
_info "  KMOD_DEB_DIR    : $KMOD_DEB_DIR"
_info "  SCENARIOS       : ${SCENARIOS[*]}"
_info "==========================================="

# ── Dependency check ──────────────────────────────────────────────────────────
for _cmd in python3 dpkg chroot mount umount; do
    command -v "$_cmd" &>/dev/null || _die "Required command not found: $_cmd"
done

[[ -f "$RESOLVER" ]] || _die "Resolver script not found: $RESOLVER"
[[ -f "$BASERFSDIR/etc/buildinfo" ]] || _die "Base rootfs is incomplete or missing: $BASERFSDIR"

# ── Step 1: Resolve package lists ────────────────────────────────────────────
_info "Step 1: Resolving package lists via resolve_runtime_pkgs.py ..."

_resolver_out=$(python3 "$RESOLVER" -m "$MACHINE" -s "${SCENARIOS[@]}" --format shell) \
    || _die "resolve_runtime_pkgs.py failed"
eval "$_resolver_out"
# Variables now available: $KERNEL_MODULE_DEBS  $NXP_APP_DEBS  $RUNTIME_DEBS

_info "  kernel module pkgs : $(echo $KERNEL_MODULE_DEBS | wc -w)"
_info "  NXP app pkgs       : $(echo $NXP_APP_DEBS       | wc -w)"
_info "  Debian runtime pkgs: $(echo $RUNTIME_DEBS       | wc -w)"

# ── Mount / umount helpers ────────────────────────────────────────────────────
rfs_mount() {
    mount --bind /proc "$1/proc"
    mount --bind /sys  "$1/sys"
    mount --bind /dev  "$1/dev"
    mount --bind /dev/pts "$1/dev/pts"
}

rfs_umount() {
    for mnt in dev/pts dev sys/kernel/security sys proc; do
        if mountpoint -q "$1/$mnt" 2>/dev/null; then
            if ! umount "$1/$mnt" 2>/dev/null; then
                sleep 2
                umount -f "$1/$mnt" || true
            fi
        fi
    done
}

_cleanup() {
    rfs_umount $DESTRFSDIR
    rm -f "$DESTRFSDIR/usr/bin/qemu-aarch64-static" 2>/dev/null || true
    rm -rf "$DEB_STAGE" 2>/dev/null || true
    _info "Cleanup done."
}
trap _cleanup EXIT

# ── Step 2: Clone base rootfs -> target rootfs ────────────────────────────────
_info "Step 2: Cloning base rootfs -> $DESTRFSDIR ..."

if [[ -d "$DESTRFSDIR" ]]; then
    _warn "Target rootfs already exists, removing: $DESTRFSDIR"
    rfs_umount $DESTRFSDIR
    rm -rf "$DESTRFSDIR" || _die "Failed to remove existing target rootfs: $DESTRFSDIR"
fi
mkdir -p "$DESTRFSDIR"

rfs_umount $BASERFSDIR
cp -a --reflink=auto "$BASERFSDIR/." "$DESTRFSDIR/" 2>/dev/null \
    || cp -a "$BASERFSDIR/." "$DESTRFSDIR/" \
    || _die "Failed to clone base rootfs"

_info "  Base rootfs cloned successfully."

# ── Step 3: Setup qemu-aarch64-static for cross-arch chroot ──────────────────
_info "Step 3: Setting up qemu-aarch64-static for cross-arch chroot ..."

if [[ "$(uname -m)" != "aarch64" ]]; then
    [[ -f /usr/bin/qemu-aarch64-static ]] \
        || _die "qemu-aarch64-static not found. Install: apt-get install qemu-user-static"
    cp /usr/bin/qemu-aarch64-static "$DESTRFSDIR/usr/bin/qemu-aarch64-static"
    if update-binfmts --display qemu-aarch64 2>/dev/null | grep -q disabled; then
        update-binfmts --enable qemu-aarch64
    fi
fi

# ── Step 4: Find and stage .deb packages into target rootfs ──────────────────
_info "Step 4: Staging .deb packages into $DEB_STAGE ..."
mkdir -p "$DEB_STAGE"

_stage_errors=0

_find_and_stage_deb() {
    local pkg="$1"
    local search_dir="$2"
    local found
    found=$(find "$search_dir" -maxdepth 1 -name "${pkg}_*.deb" 2>/dev/null | head -n1)
    if [[ -z "$found" ]]; then
        _warn "  [MISSING] $pkg  (searched in $search_dir)"
        return 1
    fi
    cp -f "$found" "$DEB_STAGE/"
    _info "  [STAGED ] $(basename "$found")"
}

_info "  -- Staging kernel module debs from $KMOD_DEB_DIR --"
for _pkg in $KERNEL_MODULE_DEBS; do
    _find_and_stage_deb "$_pkg" "$KMOD_DEB_DIR" || (( _stage_errors += 1 )) || true
done

_info "  -- Staging NXP app debs from $APP_DEB_DIR --"
for _pkg in $NXP_APP_DEBS; do
    _find_and_stage_deb "$_pkg" "$APP_DEB_DIR" || (( _stage_errors += 1 )) || true
done

[[ "$_stage_errors" -gt 0 ]] && _warn "$_stage_errors deb package(s) not found, continuing ..."

_staged_count=$(find "$DEB_STAGE" -name '*.deb' | wc -l)
[[ "$_staged_count" -eq 0 ]] && _die "No .deb packages staged. Aborting."
_info "  Total staged: $_staged_count .deb files."

# ── Step 5: chroot + apt-get install Debian official runtime packages ─────────
_info "Step 5: Installing Debian official runtime packages via apt-get ..."

rfs_mount $DESTRFSDIR

chroot "$DESTRFSDIR" /usr/bin/env LC_ALL=C LANG=C \
    apt-get update || _die "apt-get update failed"

_apt_ok=0
for _attempt in 1 2 3; do
    _info "  apt-get install attempt $_attempt/3 ..."
    if chroot "$DESTRFSDIR" /usr/bin/env LC_ALL=C LANG=C \
            apt-get install -y --no-install-recommends $RUNTIME_DEBS; then
        _apt_ok=1
        break
    fi
    _warn "  attempt $_attempt/3 failed, running apt-get update --fix-missing ..."
    chroot "$DESTRFSDIR" /usr/bin/env LC_ALL=C LANG=C \
        apt-get update --fix-missing || true
done

[[ "$_apt_ok" -eq 1 ]] || _die "apt-get install failed after 3 attempts"
_info "  Debian runtime packages installed successfully."

# ── Step 6: chroot + dpkg -i to install NXP packages ─────────────────────────
_info "Step 6: Installing NXP app and kernel-module .deb packages via dpkg ..."

_install_ok=1
if ! chroot "$DESTRFSDIR" /usr/bin/env LC_ALL=C LANG=C \
        /bin/bash -c 'dpkg -i --force-overwrite /tmp/nxp_apps_deb/*.deb'; then
    _warn "dpkg reported errors (likely unmet deps), running apt-get install --fix-broken ..."
    chroot "$DESTRFSDIR" /usr/bin/env LC_ALL=C LANG=C \
        apt-get install -y --fix-broken || _install_ok=0
    if [[ "$_install_ok" -eq 1 ]]; then
        chroot "$DESTRFSDIR" /usr/bin/env LC_ALL=C LANG=C \
            /bin/bash -c 'dpkg -i --force-overwrite /tmp/nxp_apps_deb/*.deb' || _install_ok=0
    fi
fi

# Create cert.pem symlink to prevent OpenSSL from removing it(work around)
if [ ! -L "$DESTRFSDIR/usr/lib/ssl/cert.pem" ] && [ ! -e "$DESTRFSDIR/usr/lib/ssl/cert.pem" ]; then
    ln -sf /etc/ssl/certs/ca-certificates.crt "$DESTRFSDIR/usr/lib/ssl/cert.pem"
fi

if [[ "$_install_ok" -ne 1 ]]; then
    trap - EXIT
    _cleanup
    _die "Failed to install NXP .deb packages into $DESTRFSDIR"
fi
_info "  NXP packages installed successfully."

# ── Step 7: Apply platform configuration ─────────────────────────────────────
_info "Step 7: Applying platform configuration via distroplatcfg ..."

DISTROPLATCFG="$FBDIR/src/system/distroplatcfg"

[[ -f "$DISTROPLATCFG" ]] \
    || _die "distroplatcfg not found: $DISTROPLATCFG"
[[ -x "$DISTROPLATCFG" ]] \
    || chmod +x "$DISTROPLATCFG"

"$DISTROPLATCFG" "$DESTRFSDIR" \
    || _die "distroplatcfg failed for $DESTRFSDIR"

_info "  Platform configuration applied successfully."

# ── Step 8: Cleanup staged debs and unmount ───────────────────────────────────
_info "Step 8: Cleaning up staged .deb files ..."
rm -rf "$DEB_STAGE"

chroot "$DESTRFSDIR" /usr/bin/env LC_ALL=C LANG=C apt-get clean
chroot "$DESTRFSDIR" /usr/bin/env LC_ALL=C LANG=C apt-get autoclean
rm -rf "$DESTRFSDIR/var/lib/apt/lists/"*
rm -rf "$DESTRFSDIR/tmp/"*

rfs_umount $DESTRFSDIR

_info "===== deploy_target_rfs.sh completed successfully ====="
_info "  Target rootfs: $DESTRFSDIR"
