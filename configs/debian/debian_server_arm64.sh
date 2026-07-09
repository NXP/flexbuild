#!/bin/bash
set -euo pipefail

SUITE=trixie
ARCH=arm64
ROOTDIR=${1:-/tmp/rootfs}
KEYRING="/usr/share/keyrings/debian-archive-keyring.gpg"

DEBIAN_MIRRORS="${DEBIAN_MIRRORS:-http://deb.debian.org/debian}"
IFS=' ' read -r -a MIRRORS <<< "$DEBIAN_MIRRORS"

PACKAGES=()
if [ $# -gt 1 ]; then
  EXTRA_PACKAGES=("${@:2}")
  PACKAGES+=("${EXTRA_PACKAGES[@]}")
fi
PACKAGES=($(printf '%s\n' "${PACKAGES[@]}" | awk '!seen[$0]++'))

#echo "Packages to install: $(IFS=,; echo "${PACKAGES[*]}")"

echo "sources.list: ${MIRRORS[@]}"

# echo "$(IFS=,; echo "${PACKAGES[*]}")"

mmdebstrap \
  --arch=$ARCH \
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
  --variant=standard \
  --components=main,contrib \
  --keyring="$KEYRING" \
  --mode=auto \
  --include="$(IFS=,; echo "${PACKAGES[*]}")" \
  "$SUITE" \
  "$ROOTDIR" \
  "${MIRRORS[@]}"

