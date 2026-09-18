#!/bin/bash
# nxp-firstboot.sh
#
# Executed exactly once, on the first boot of the target, by the
# nxp-firstboot.service systemd unit. The unit uses a sentinel file
# (/var/lib/nxp/firstboot.done) via ConditionPathExists so it will not
# run again on subsequent boots.
#
# This script is only a dispatcher: it runs every executable script found
# in /etc/nxp/firstboot.d in lexical order. To add a first-boot task, just
# drop an executable script into that directory (for example
# /etc/nxp/firstboot.d/10-resize.sh); there is no need to edit this file or
# the systemd unit.

set -e

SENTINEL_DIR=/var/lib/nxp
SENTINEL=$SENTINEL_DIR/firstboot.done
DROPIN_DIR=/etc/nxp/firstboot.d

log() { echo "[nxp-firstboot] $*"; }

log "Running first boot setup"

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

# Mark first boot as done so this service does not run again.
mkdir -p "$SENTINEL_DIR"
date -u +"%Y-%m-%dT%H:%M:%SZ" > "$SENTINEL"

log "First boot setup complete"
exit 0
