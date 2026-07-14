#!/bin/bash
set -euo pipefail

SUITE=trixie
ARCH=arm64
ROOTDIR=${1:-/tmp/rootfs}
KEYRING="/usr/share/keyrings/debian-archive-keyring.gpg"

DEBIAN_MIRRORS="${DEBIAN_MIRRORS:-http://deb.debian.org/debian}"
IFS=' ' read -r -a MIRRORS <<< "$DEBIAN_MIRRORS"


if [ $# -gt 1 ]; then
    mapfile -t PACKAGES < <(
        printf '%s\n' "${@:2}" |
        awk 'NF && !seen[$0]++'
    )
else
    PACKAGES=()
fi

INCLUDE_OPT=()
if [ "${#PACKAGES[@]}" -gt 0 ]; then
	INCLUDE_OPT=(--include="$(IFS=,; echo "${PACKAGES[*]}")")
fi

#echo "Packages to install: $(IFS=,; echo "${PACKAGES[*]}")"

echo "sources.list: ${MIRRORS[@]}"

# echo "$(IFS=,; echo "${PACKAGES[*]}")"

mmdebstrap \
  --arch="$ARCH" \
  --aptopt='Acquire::Retries=5' \
  --aptopt='Acquire::Queue-Mode=access' \
  --aptopt='Acquire::http::Pipeline-Depth=200' \
  --aptopt='Acquire::http::Timeout=30' \
  --aptopt='Acquire::https::Timeout=30' \
  --aptopt='Acquire::Languages="none"' \
  --aptopt='APT::Get::Assume-Yes=true' \
  --aptopt='APT::Acquire::Retries=5' \
  --aptopt='DPkg::Options::=--force-confnew' \
  --aptopt='DPkg::Options::=--force-unsafe-io' \
  --aptopt='Dpkg::Progress-Fancy=1' \
  --skip=download/bytecode \
  --variant=minbase \
  --components=main,contrib \
  --keyring="$KEYRING" \
  --mode=auto \
  "${INCLUDE_OPT[@]}" \
  "$SUITE" \
  "$ROOTDIR" \
  "${MIRRORS[@]}"

