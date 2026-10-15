#!/bin/bash
# setup-nxp-debpkgs.sh - configure the NXP Debian package repository.
#
# Installs the NXP apt signing key and source list so that NXP packages can
# be installed later with apt. This script is intentionally side-effect light:
# it only configures the repository, it does NOT run "apt update".
#
# It works both inside a host build chroot and natively on the target board.
# It only performs the configuration when the network is reachable; if there
# is no connectivity it exits successfully without touching apt configuration.

set +e

log() { echo "[INFO] $*"; }

GPG_KEY_URL="https://www.nxp.com/lgfiles/sdk/debpkgs/nxp-debpkgs.gpg.key"
SOURCES_URL="https://www.nxp.com/lgfiles/sdk/debpkgs/nxp-debpkgs.sources"
KEYRING="/usr/share/keyrings/nxp-debpkgs.gpg"
SOURCES="/etc/apt/sources.list.d/nxp-debpkgs.sources"

# Check network connectivity to the NXP download host. Return 0 if reachable.
network_ok() {
    curl -fsSL --connect-timeout 5 --max-time 15 -o /dev/null \
        "https://www.nxp.com/" >/dev/null 2>&1
}

if ! network_ok; then
    log "No network connectivity to nxp.com; skipping NXP Debian repo setup."
    exit 0
fi

log "Configuring NXP Debian package repository..."

# Download and install GPG key.
# Skip entirely if the keyring is already present and non-empty.
# Otherwise download to a temp file first so a failed/404 download never pipes
# empty data into gpg (which would otherwise prompt interactively to overwrite
# an existing keyring). Use "gpg --batch --yes" to disable all prompts.
if [ -s "$KEYRING" ]; then
    log "NXP apt keyring already present, skipping download: $KEYRING"
else
    tmp_key="$(mktemp)"
    if curl -fsSL --connect-timeout 5 --max-time 60 "$GPG_KEY_URL" -o "$tmp_key" \
            && [ -s "$tmp_key" ] \
            && gpg --batch --yes --dearmor -o "$KEYRING" "$tmp_key"; then
        log "Installed NXP apt keyring: $KEYRING"
    else
        echo "[WARN] Failed to install NXP apt keyring (URL: $GPG_KEY_URL)" >&2
    fi
    rm -f "$tmp_key"
fi

# Download source configuration.
# Skip entirely if the sources file is already present and non-empty.
# Otherwise download to a temp file first, then install it only when the
# download succeeded and produced non-empty content.
if [ -s "$SOURCES" ]; then
    log "NXP apt sources already present, skipping download: $SOURCES"
else
    tmp_src="$(mktemp)"
    if curl -fsSL --connect-timeout 5 --max-time 60 "$SOURCES_URL" -o "$tmp_src" \
            && [ -s "$tmp_src" ]; then
        mv -f "$tmp_src" "$SOURCES"
        log "Installed NXP apt sources: $SOURCES"
    else
        echo "[WARN] Failed to install NXP apt sources (URL: $SOURCES_URL)" >&2
    fi
    rm -f "$tmp_src"
fi

# Note: "apt update" is intentionally NOT run here; the repository is only
# configured. Package indexes are refreshed on demand later.
log "NXP Debian package repository configured."
