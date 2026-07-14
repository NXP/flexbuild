#!/bin/bash
#
# Copyright 2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause
#
# logging and output utilities
#

[ -n "$FBDEBUG" ] && set -xe || set -e
[ -n "$MKDEBUG" ] && SHFLAGS="-ex -o pipefail -c" || SHFLAGS="-c "

# Color definitions
red='\e[0;41m'
RED='\e[1;31m'
GREEN='\e[1;32m'
green='\e[0;32m'
yellow='\e[5;43m'
YELLOW='\e[1;33m'
NC='\e[0m'

# Logging functions with color output
fbprint_e() {
    echo -e "${RED}$1 ${NC}"
}

fbprint_n() {
    echo -e "${green}\n$1 ${NC}"
}

fbprint_w() {
    echo -e "${YELLOW}$1 ${NC}"
}

fbprint_d() {
    echo -e "${GREEN}$1     [Done] ${NC}"
}

# Log level control functions
# LOG_LEVEL: 0=verbose, 1=quiet stdout, 2=quiet all
log_mute() {
  case "${LOG_LEVEL:-2}" in
    0)
      "$@"
      ;;
    1)
      "$@" >/dev/null
      ;;
    2)
      "$@" >/dev/null 2>&1 || {
        echo "Error: Command '$*' failed. Please export LOG_LEVEL=0 and retry."
        exit 1
      }
      ;;
    *)
      echo "Error LOG_LEVEL must be 0, 1 or 2" >&2
      exit 1
      ;;
  esac
}

# Show output with a rolling window of the last few lines (useful for progress indicators)
# SHOW_LINES controls how many lines stay visible (default 3)
show_one_line() {
  local nlines="${SHOW_LINES:-3}"
  case "${LOG_LEVEL:-2}" in
    0)
      "$@"
      ;;
    1)
      "$@" >/dev/null
      ;;
    2)
      local -a buf=()
      local i
      # Reserve nlines blank rows for the rolling window
      for ((i = 0; i < nlines; i++)); do
        echo
      done
      "$@" 2>&1 | while IFS= read -r line; do
        # Keep only the most recent nlines lines
        buf+=("$line")
        if [ "${#buf[@]}" -gt "$nlines" ]; then
          buf=("${buf[@]:1}")
        fi
        # Move cursor up to the top of the window, then redraw each buffered line
        printf "\033[%dA" "$nlines"
        for ((i = 0; i < nlines; i++)); do
          printf "\033[2K\r%s\n" "${buf[i]:-}"
        done
      done
      ;;
    *)
      echo "Error LOG_LEVEL must be 0, 1 or 2" >&2
      exit 1
      ;;
  esac
}

