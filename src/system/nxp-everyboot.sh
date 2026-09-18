#!/bin/bash
# nxp-everyboot.sh
#
# Executed on every boot of the target by the nxp-everyboot.service
# systemd unit.
#
# This script is only a dispatcher: it runs every executable script found
# in /etc/nxp/everyboot.d in lexical order. To add an every-boot task, just
# drop an executable script into that directory (for example
# /etc/nxp/everyboot.d/10-mytask.sh); there is no need to edit this file or
# the systemd unit.

set -e

DROPIN_DIR=/etc/nxp/everyboot.d

log() { echo "[nxp-everyboot] $*"; }

log "Running every boot setup"

if [ -d "$DROPIN_DIR" ]; then
    for script in "$DROPIN_DIR"/*; do
        [ -f "$script" ] || continue
        [ -x "$script" ] || continue
        log "Running $script"
        "$script" || log "WARNING: $script exited with status $?"
    done
else
    log "No drop-in directory $DROPIN_DIR, nothing to do"
fi

log "Every boot setup complete"
exit 0
