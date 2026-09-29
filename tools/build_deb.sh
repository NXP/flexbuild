#!/bin/bash
# tools/build_deb.sh - Debian .deb packaging engine for flexbuild app recipes.
#
# Builds a single runtime .deb for the recipe described by a .mk file, using
# the per-recipe PKGROOT produced by the pkgbuild.mk model (Yocto ${D}).
#
# Usage:
#   bash tools/build_deb.sh <pkg-source-dir> [platform]
#
# Example:
#   bash tools/build_deb.sh src/apps/multimedia/imx_vpu_hantro
#   bash tools/build_deb.sh src/apps/multimedia/imx_vpu_hantro imx8mp
#   DEBDIR=$FBOUTDIR/linux/modules bash tools/build_deb.sh src/linux/kmod ls1043a
#
# <pkg-source-dir> is the directory that holds the recipe's debian/ control
# directory. The recipe name is the basename of that directory (e.g.
# imx_vpu_hantro), and it must match the pkg_dirs recipe name used by the .mk.
#
# [platform] is an optional argument. When provided, it overrides the platform
# tag that would otherwise be derived from the active MACHINE.
#
# Required environment (exported by the flexbuild Makefile):
#   FBDIR            - flexbuild root directory
#   FBOUTDIR         - build output root (build_<DISTRIB_VERSION>)
#   DISTRIB_VERSION  - release string (e.g. lsdk2612)
#   MACHINE          - active target machine (e.g. imx8mpevk)
#   ARCH             - target arch (e.g. arm64)
#   DEBDIR           - optional; output directory for the resulting .deb.
#                      When unset it defaults to
#                      $FBOUTDIR/apps/apps_debian_$MACHINE. Set it to route
#                      different package classes (e.g. apps vs. kernel modules)
#                      into separate output directories.
#
# Package naming (per flexbuild packaging spec):
#   {package}_{upstream}+{release}-{rev}_{arch}.deb
#     package  : Package field from debian/control, verbatim. Any @PLATFORM@
#                token in that field is replaced by the derived platform tag.
#     release  : DISTRIB_VERSION (e.g. lsdk2612)
#     upstream : Version field from debian/control
#     rev      : fixed 'r0'
#     arch     : ARCH (e.g. arm64)
#
# debian/ control directory contents:
#   debian/control              - binary package control (single Package)
#   debian/install              - one path glob per line, relative to PKGROOT
#   debian/<pkgname>.lintian-overrides  - optional

set -euo pipefail

# Fixed Debian revision component for all packages built by this engine.
readonly REV="r0"

# --------------------------------------------------------------------------
# Reproducible builds: pin a single timestamp for the whole packaging run.
#
# SOURCE_DATE_EPOCH is the cross-tool standard (dpkg, gzip, tar, many
# compilers honor it). We normalize every file mtime to this value and let
# dpkg-deb clamp the tar member timestamps to it, so that rebuilding the same
# inputs yields a byte-identical .deb (same md5).
#
# The authoritative value is set and exported by the top-level Makefile
# (default 2026-09-01 00:00:00 UTC = 1756684800), so normal builds inherit it.
# The fallback below only matters when this script is invoked standalone
# (outside make); keep it aligned with the Makefile default so the result is
# still deterministic.
# --------------------------------------------------------------------------
export SOURCE_DATE_EPOCH="${SOURCE_DATE_EPOCH:-1756684800}"



# --------------------------------------------------------------------------
# parse_args - Validate positional arguments and required input files.
# Sets: PKG_SRC_DIR, PLATFORM_OVERRIDE, RECIPE, DEBIAN_DIR
# --------------------------------------------------------------------------
parse_args() {
    PKG_SRC_DIR="${1:-}"
    PLATFORM_OVERRIDE="${2:-}"

    if [ -z "${PKG_SRC_DIR}" ]; then
        echo "ERROR: Usage: $0 <pkg-source-dir> [platform]" >&2
        exit 1
    fi
    if [ ! -f "${PKG_SRC_DIR}/debian/control" ]; then
        echo "ERROR: ${PKG_SRC_DIR}/debian/control not found" >&2
        exit 1
    fi

    # Recipe name = basename of the package source dir.
    RECIPE="$(basename "${PKG_SRC_DIR}")"
    # Use the recipe's debian/ directory directly.
    DEBIAN_DIR="${PKG_SRC_DIR}/debian"
}

# --------------------------------------------------------------------------
# check_env - Ensure the required environment variables are set.
# --------------------------------------------------------------------------
check_env() {
    : "${FBDIR:?FBDIR must be set}"
    : "${FBOUTDIR:?FBOUTDIR must be set}"
    : "${DISTRIB_VERSION:?DISTRIB_VERSION must be set}"
    : "${MACHINE:?MACHINE must be set}"
    : "${ARCH:?ARCH must be set}"
}

# --------------------------------------------------------------------------
# derive_platform - Map the active MACHINE to a platform tag. Used to resolve
# any @PLATFORM@ token embedded in the Package field.
#   imx8*  -> specific imx8 variant (imx8mp, imx8mm, imx8qm, ...)
#   imx93* -> imx93,  imx95* -> imx95,  imx91* -> imx91
#   ls1028a* -> ls1028a, ls1043a* -> ls1043a, ls1046a* -> ls1046a,
#   lx2160a* -> lx2160a
#   ls*/lx* -> ls
# --------------------------------------------------------------------------
derive_platform() {
    case "${MACHINE}" in
        *imx93*)  echo "imx93" ;;
        *imx95*)  echo "imx95" ;;
        *imx91*)  echo "imx91" ;;
        *imx8mp*) echo "imx8mp" ;;
        *imx8mq*) echo "imx8mq" ;;
        *imx8mm*) echo "imx8mm" ;;
        *imx8mn*) echo "imx8mn" ;;
        *imx8qm*) echo "imx8qm" ;;
        *imx8*)   echo "imx8" ;;
        ls1028a*) echo "ls1028a" ;;
        ls1043a*) echo "ls1043a" ;;
        ls1046a*) echo "ls1046a" ;;
        lx2160a*) echo "lx2160a" ;;
        ls*|lx*)  echo "ls" ;;
        *)        echo "${MACHINE}" ;;
    esac
}

# --------------------------------------------------------------------------
# resolve_platform - Pick the platform tag, honoring the CLI override.
# Sets: PLATFORM
# --------------------------------------------------------------------------
resolve_platform() {
    if [ -n "${PLATFORM_OVERRIDE}" ]; then
        PLATFORM="${PLATFORM_OVERRIDE}"
    else
        PLATFORM="$(derive_platform)"
    fi
}

# --------------------------------------------------------------------------
# resolve_pkgroot - Locate the recipe PKGROOT (Yocto ${D}) produced by build.
# Sets: PKGROOT_SRC
# --------------------------------------------------------------------------
resolve_pkgroot() {
    PKGROOT_SRC="${FBOUTDIR}/pkgroot/${RECIPE}"
    if [ ! -d "${PKGROOT_SRC}" ]; then
        echo "ERROR: recipe pkgroot not found: ${PKGROOT_SRC}" >&2
        echo "       (build the recipe with 'make ${RECIPE}' first)" >&2
        exit 1
    fi
}

# --------------------------------------------------------------------------
# read_control_fields - Parse the upstream Version and Package fields from the
# debian/control template, and compose the package name and .deb filename.
# Sets: PKG_VER, CTRL_PACKAGE, FULL_NAME, CTRL_VERSION, DEB_FILENAME
# --------------------------------------------------------------------------
read_control_fields() {
    # The new control format carries the upstream version directly in
    # "Version:". Any embedded token (e.g. @PKG_VERSION@) is resolved by the
    # sed pass in gen_control, after PLATFORM and DISTRIB_VERSION are known.
    PKG_VER="$(grep -m1 '^Version:' "${DEBIAN_DIR}/control" \
               | sed 's/^Version:[[:space:]]*//;s/[[:space:]]*$//')"
    if [ -z "${PKG_VER}" ]; then
        echo "ERROR: no Version field in ${PKG_SRC_DIR}/debian/control" >&2
        exit 1
    fi

    # FULL_NAME comes solely from the debian/control Package field. Any
    # @PLATFORM@ token in that field is replaced by the derived platform tag.
    CTRL_PACKAGE="$(grep -m1 '^Package:' "${DEBIAN_DIR}/control" \
                    | sed 's/^Package:[[:space:]]*//;s/[[:space:]]*$//')"
    if [ -z "${CTRL_PACKAGE}" ]; then
        echo "ERROR: no Package field in ${PKG_SRC_DIR}/debian/control" >&2
        exit 1
    fi
    FULL_NAME="${CTRL_PACKAGE//@PLATFORM@/${PLATFORM}}"

    # dpkg requires the control Version upstream portion to start with a digit,
    # but the release tag (e.g. lsdk2612) begins with a letter. Put the
    # upstream version first in the control Version so it is a valid Debian
    # version. The same version string is used both for the control Version
    # field and the .deb filename: {upstream}+{release}-{rev}.
    CTRL_VERSION="${PKG_VER}+${DISTRIB_VERSION}-${REV}"
    DEB_FILENAME="${FULL_NAME}_${CTRL_VERSION}_${ARCH}.deb"
}

# --------------------------------------------------------------------------
# check_tools - Ensure required host tools exist and prepare the output dir.
# Sets: DEB_OUTDIR, STRIP_CMD
#
# Output directory precedence:
#   1. $DEBDIR environment variable, if set (callers route apps vs. kernel
#      modules into separate trees by exporting DEBDIR)
#   2. default: $FBOUTDIR/apps/apps_debian_$MACHINE
# --------------------------------------------------------------------------
check_tools() {
    DEB_OUTDIR="${DEBDIR:-${FBOUTDIR}/apps/apps_debian_${MACHINE}}"
    mkdir -p "${DEB_OUTDIR}"

    if ! command -v dpkg-deb >/dev/null 2>&1; then
        echo "ERROR: dpkg-deb not found. Install dpkg." >&2
        exit 1
    fi

    STRIP_CMD=$(command -v aarch64-linux-gnu-strip 2>/dev/null || command -v strip)

    # --clamp-mtime is only available in newer dpkg-deb (>= 1.18.11). Older
    # versions reject it. Since normalize_stage already forces every mtime to
    # SOURCE_DATE_EPOCH, the flag is only belt-and-suspenders, so add it only
    # when the local dpkg-deb actually supports it.
    CLAMP_OPT=""
    if dpkg-deb --help 2>&1 | grep -q -- '--clamp-mtime'; then
        CLAMP_OPT="--clamp-mtime"
    fi
}

# --------------------------------------------------------------------------
# make_staging - Create the temporary staging root and register cleanup.
# Sets: PKGBUILD, STAGE
# --------------------------------------------------------------------------
make_staging() {
    PKGBUILD=$(mktemp -d)
    trap 'rm -rf "${PKGBUILD}"' EXIT
    STAGE="${PKGBUILD}/root"
    mkdir -p "${STAGE}"
}

# --------------------------------------------------------------------------
# stage_install - Assemble the staging root from the install globs (relative
# to PKGROOT_SRC).
# --------------------------------------------------------------------------
stage_install() {
    # The install list is a single debian/install file: one path glob per
    # line, relative to PKGROOT_SRC.
    local install_file="${DEBIAN_DIR}/install"
    if [ ! -f "${install_file}" ]; then
        echo "ERROR: no install file found: ${install_file}" >&2
        exit 1
    fi

    local line src rel dst_dir _matched
    while IFS= read -r line || [ -n "${line}" ]; do
        [[ "${line}" =~ ^[[:space:]]*$ ]] && continue
        [[ "${line}" =~ ^# ]] && continue
        _matched=0
        for src in ${PKGROOT_SRC}/${line}; do
            # Accept regular files/dirs AND symlinks (including dangling ones,
            # e.g. systemd .wants links that point to absolute target paths).
            [ -e "${src}" ] || [ -L "${src}" ] || continue
            _matched=1
            rel="${src#${PKGROOT_SRC}/}"
            dst_dir="${STAGE}/$(dirname "${rel}")"
            mkdir -p "${dst_dir}"
            cp -a "${src}" "${dst_dir}/"
        done
        if [ "${_matched}" = "0" ]; then
            echo "    WARNING: no match for: ${line}"
        fi
    done < "${install_file}"

}

# --------------------------------------------------------------------------
# normalize_stage - Strip binaries, normalize timestamps and permissions.
# --------------------------------------------------------------------------
normalize_stage() {
    find "${STAGE}/usr/lib" "${STAGE}/usr/local/lib" -name "*.so*" -type f \
        -exec "${STRIP_CMD}" --strip-unneeded {} \; 2>/dev/null || true
    find "${STAGE}/usr/bin" "${STAGE}/usr/local/bin" -type f ! -name "*.py" \
        -exec "${STRIP_CMD}" --strip-unneeded {} \; 2>/dev/null || true

    # Reproducible builds: normalize every file/dir mtime to SOURCE_DATE_EPOCH
    # instead of the current wall-clock time. Using a fixed timestamp is what
    # lets an unchanged input tree rebuild to a byte-identical .deb.
    local fixed_ts
    fixed_ts=$(date -d "@${SOURCE_DATE_EPOCH}" +%Y%m%d%H%M.%S)
    find "${STAGE}" \( -type f -o -type d \) \
        -exec touch -t "${fixed_ts}" {} \; 2>/dev/null || true
}

# --------------------------------------------------------------------------
# copy_overrides - Copy optional lintian overrides into the staging tree.
# --------------------------------------------------------------------------
copy_overrides() {
    local override_src="" cand
    for cand in "${DEBIAN_DIR}/${CTRL_PACKAGE}.lintian-overrides" \
                "${DEBIAN_DIR}/${FULL_NAME}.lintian-overrides"; do
        if [ -f "${cand}" ]; then override_src="${cand}"; break; fi
    done
    if [ -n "${override_src}" ]; then
        mkdir -p "${STAGE}/usr/share/lintian/overrides"
        cp "${override_src}" "${STAGE}/usr/share/lintian/overrides/${FULL_NAME}"
    fi
}

# --------------------------------------------------------------------------
# gen_control - Generate DEBIAN/control from the debian/control template.
# --------------------------------------------------------------------------
gen_control() {
    local installed_size debdir maintainer
    installed_size=$(du -sk "${STAGE}" | awk '{print $1}')
    debdir="${STAGE}/DEBIAN"
    mkdir -p "${debdir}"
    maintainer=$(grep -m1 '^Maintainer:' "${DEBIAN_DIR}/control" | sed 's/^Maintainer:[[:space:]]*//' || true)

    # Emit a clean binary control: the single Package stanza with resolved
    # fields.
    awk \
        -v pkgname="${FULL_NAME}" \
        -v ver="${CTRL_VERSION}" \
        -v arch="${ARCH}" \
        -v maint="${maintainer}" \
        -v isz="${installed_size}" '
        BEGIN { in_pkg=0 }
        /^Package:/ { in_pkg=1; print "Package: " pkgname; next }

        in_pkg==0 { next }
        /^Version:/ { next }
        /^Architecture:/ { print "Architecture: " arch; next }
        /^Installed-Size:/ { next }
        /^Maintainer:/ { got_maint=1; print; next }
        /^$/ { exit }
        { print }
    ' "${DEBIAN_DIR}/control" > "${debdir}/control.body"

    {
        head -1 "${debdir}/control.body"
        echo "Version: ${CTRL_VERSION}"
        grep -q '^Maintainer:' "${debdir}/control.body" || { [ -n "${maintainer}" ] && echo "Maintainer: ${maintainer}"; }
        echo "Installed-Size: ${installed_size}"
        tail -n +2 "${debdir}/control.body"
    } | sed \
        -e "s/@PKG_VERSION@/${PKG_VER}/g" \
        -e "s/@PLATFORM@/${PLATFORM}/g" \
        -e "s/@DISTRIB_VERSION@/${DISTRIB_VERSION}/g" \
        -e "s/@INSTALLED_SIZE@/${installed_size}/g" \
        -e "s/\${binary:Version}/${CTRL_VERSION}/g" \
        -e "s/\${source:Version}/${CTRL_VERSION}/g" \
        -e "/^Depends:[[:space:]]*$/d" \
        > "${debdir}/control"
    rm -f "${debdir}/control.body"

    if ! grep -q "^Package:" "${debdir}/control"; then
        echo "ERROR: generated control is empty for ${RECIPE}" >&2
        exit 1
    fi
}

# --------------------------------------------------------------------------
# copy_maint_scripts - Copy optional maintainer scripts (postinst, prerm,
# postrm, preinst, conffiles) into DEBIAN/.
# --------------------------------------------------------------------------
copy_maint_scripts() {
    local debdir="${STAGE}/DEBIAN" mscript
    for mscript in preinst postinst prerm postrm conffiles; do
        if [ -f "${DEBIAN_DIR}/${mscript}" ]; then
            cp "${DEBIAN_DIR}/${mscript}" "${debdir}/${mscript}"
            [ "${mscript}" = "conffiles" ] || chmod 755 "${debdir}/${mscript}"
        fi
    done
}

# --------------------------------------------------------------------------
# build_deb - Invoke dpkg-deb to produce the final package.
# --------------------------------------------------------------------------
build_deb() {
    # dpkg-deb prints "dpkg-deb: building package ..." to stderr, which is
    # noise. Only show it when LOG_LEVEL=0 (verbose); otherwise suppress it.
    # Reproducible builds: --clamp-mtime tells dpkg-deb (via SOURCE_DATE_EPOCH)
    # to cap every tar member mtime at that epoch. Combined with the mtime
    # normalization in normalize_stage and dpkg's stable (sorted) member
    # ordering, rebuilding unchanged inputs yields a byte-identical .deb.
    if [ "${LOG_LEVEL:-2}" = "0" ]; then
        dpkg-deb --build --root-owner-group ${CLAMP_OPT} "${STAGE}" "${DEB_OUTDIR}/${DEB_FILENAME}"
    else
        dpkg-deb --build --root-owner-group ${CLAMP_OPT} "${STAGE}" "${DEB_OUTDIR}/${DEB_FILENAME}" >/dev/null 2>&1
    fi
    echo "==> Created: ${DEB_FILENAME}"
    echo ""
}

# --------------------------------------------------------------------------
# main - Drive the packaging pipeline stage by stage.
# --------------------------------------------------------------------------
main() {
    parse_args "$@"
    check_env
    resolve_platform
    resolve_pkgroot
    read_control_fields
    check_tools
    make_staging
    stage_install
    normalize_stage
    copy_overrides
    gen_control
    copy_maint_scripts
    build_deb
}

main "$@"
