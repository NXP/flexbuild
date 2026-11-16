#!/bin/bash

if [ $# -ne 1 ]; then
    echo "usage: poll_docker.sh <FLEXBUILD_ROOT>" >&2
    exit 2
fi

root=$1
log=/tmp/make_docker_$(id -u).log
start_file=/tmp/poll_docker_$(id -u).start
max_elapsed=2700

now=$(date +%s)
start=$(cat "$start_file" 2>/dev/null)
case "$start" in
    ''|*[!0-9]*) start=$now; echo "$now" > "$start_file" ;;
esac

sleep 120
now=$(date +%s)

matched=()
preferred=()

for id in $(docker ps -q); do
    if docker inspect "$id" --format '{{range .Mounts}}{{.Source}}{{"\n"}}{{end}}' 2>/dev/null \
         | grep -Fxq "$root" && docker exec "$id" true >/dev/null 2>&1; then
        name=$(docker inspect -f '{{.Name}}' "$id" 2>/dev/null)
        matched+=("$id $name")
        case "$name" in
            "/$(whoami)_fbdebian_"*) preferred+=("$id $name") ;;
        esac
    fi
done

if [ ${#preferred[@]} -eq 1 ]; then
    echo "DOCKER_READY=${preferred[0]}"
    rm -f "$start_file"
    exit 0
fi

if [ ${#preferred[@]} -gt 1 ]; then
    echo "DOCKER_AMBIGUOUS=$(printf '%s\n' "${preferred[@]}" | cut -d' ' -f1 | paste -sd, -)"
    rm -f "$start_file"
    exit 1
fi

if [ ${#matched[@]} -eq 1 ]; then
    echo "DOCKER_READY=${matched[0]}"
    rm -f "$start_file"
    exit 0
fi

if [ ${#matched[@]} -gt 1 ]; then
    echo "DOCKER_AMBIGUOUS=$(printf '%s\n' "${matched[@]}" | cut -d' ' -f1 | paste -sd, -)"
    rm -f "$start_file"
    exit 1
fi

if ! pgrep -u "$(id -u)" -f 'make[ ]docker' >/dev/null 2>&1; then
    echo DOCKER_MAKE_GONE
    tail -20 "$log" 2>/dev/null
    rm -f "$start_file"
    exit 1
fi

if [ $((now - start)) -ge $max_elapsed ]; then
    echo DOCKER_TIMEOUT
    tail -20 "$log" 2>/dev/null
    rm -f "$start_file"
    exit 1
fi

elapsed=$(( (now - start) / 60 ))
echo "DOCKER_POLL=RUNNING elapsed=${elapsed}min"
