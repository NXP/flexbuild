#!/bin/bash

if [ $# -lt 1 ] || [ $# -gt 2 ]; then
    echo "usage: poll_exit.sh <LOG> [interval_seconds]" >&2
    exit 2
fi

log="/tmp/$1.log"
exit_file="/tmp/$1.exit"
interval="${2:-120}"

case "$interval" in
    ''|*[!0-9]*)
        echo "usage: poll_exit.sh <LOG> [interval_seconds]" >&2
        exit 2
        ;;
esac
if [ "$interval" -lt 1 ]; then
    echo "usage: poll_exit.sh <LOG> [interval_seconds]" >&2
    exit 2
fi

if [ ! -f "$exit_file" ]; then
    sleep "$interval"
fi

tail -5 "$log" 2>/dev/null
if [ -f "$exit_file" ]; then
    v=$(cat "$exit_file")
    case "$v" in
        0) echo "POLL_EXIT=0" ;;
        ''|*[!0-9]*) echo "POLL_EXIT=INVALID:$v" ;;
        *) echo "POLL_EXIT=$v" ;;
    esac
else
    echo "POLL_EXIT=RUNNING"
fi
echo "time=$(date +%H:%M)"