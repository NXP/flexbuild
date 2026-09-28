#
# Copyright 2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause
#
# Author: Andy Tang <andy.tang@nxp.com>
#
#

.PHONY: bsp fw distroscr rfs packrfs packapp packapps itb mklinux boot board-rfs merge-apps host-dep docker




BSP_DEPS := $(KERNEL_IMAGE) itb distroscr
BSP_DEPS += $(if $(filter y,$(CONFIG_PLATFORM_LS)),atf layerscape_fw,flash.bin)
fw bsp: $(BSP_DEPS)
	@/bin/bash -e $(FBDIR)/tools/create_composite_firmware

distroscr:
	@$(BLD) distroscr

packrfs:
	@$(BLD) packrfs

itb mklinux: $(KERNEL_IMAGE)
	@$(BLD) itb

BOOT_DEPS += $(if $(filter y,$(CONFIG_PLATFORM_LS)),$(if $(filter y,$(CONFIG_SECURE_BOOT)),bsp))
boot: $(KERNEL_IMAGE) distroscr $(BOOT_DEPS)
	@/bin/bash -e $(FBDIR)/tools/create_bootpartition

RTRFS_FILE := $(RTRFSDIR)/etc/buildinfo
# Build the board rootfs: validate inputs, clone the runtime rootfs into an
# independent per-board copy, and set up qemu-user-static for the cross-arch
# chroot. merge-apps then installs the NXP app .deb packages into it.
board-rfs: $(RTRFS_FILE)
	@$(BLD) board-rfs

merge-apps:
	@$(BLD) merge-apps

host-dep:
	@$(BLD) host-dep

docker:
	+@if [ -f /.dockerenv ] || grep -q docker /proc/1/cgroup 2>/dev/null; then \
		echo "ERROR: Already inside a Docker container!" >&2; \
		echo ""; \
		exit 1; \
	fi
	@$(BLD) docker || true

rfs rfs-dev $(RFS_FILE):
	@RFS_MODE=dev /bin/bash -e $(FBDIR)/tools/distro_debian

rfs-base:
	@RFS_MODE=base /bin/bash -e $(FBDIR)/tools/distro_debian

rfs-runtime $(RTRFS_FILE):
	@RFS_MODE=runtime /bin/bash -e $(FBDIR)/tools/distro_debian

wic:
	@$(BLD) wic
