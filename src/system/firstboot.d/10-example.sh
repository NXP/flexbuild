#!/bin/bash
# Example first-boot task. Runs once on the first boot via nxp-firstboot.sh.
# Copy this file, rename it (keep it executable), and put your commands here.
# Scripts run in lexical order, so use a NN- numeric prefix to control order.

echo "[firstboot 10-example] hello from first boot"
exit 0
