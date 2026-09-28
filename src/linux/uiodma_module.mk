# Copyright 2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause
#
# uiodma_module - Yocto-like out-of-tree kernel module build.
#
# UIO (Userspace I/O) DMA buffer driver from
# https://github.com/nxp-imx-support/uiodma-driver
#
# Mirrors the Yocto recipe (meta-imx: recipes-kernel/uiodma/uiodma_1.0.0.bb):
# it builds only the "uiodma_cache_management" subdir (S = .../uiodma_cache_management)
# as a standard external kernel module (KBUILD M=<srcdir> modules) and suppresses
# the kernel-API-change warnings-as-errors via ccflags-y.
#
# NOTE: the upstream in-tree Makefile hard-codes M=$(PWD) and obj-m=uiodma.o,
# which breaks when invoked from an arbitrary CWD. We therefore drive the kernel
# KBUILD directly with M=$(uiodma_module_S) and obj-m=uiodma.o, ignoring the
# upstream Makefile.
#
# See include/pkgbuild.mk for the full description of the S/B/pkgroot/sysroot
# model. This kernel module has NO package dependencies, so it builds directly
# against the read-only base sysroot and installs only into its own pkgroot
# (Yocto ${D}).

$(eval $(call pkg_dirs,uiodma_module,linux))

# Only the cache-management variant is built/shipped (matches the Yocto recipe).
uiodma_module_SRC := $(uiodma_module_S)/uiodma_cache_management
uiodma_module_CCFLAGS := -Wno-error=incompatible-pointer-types -Wno-error=missing-prototypes

uiodma_module: $(KERNEL_IMAGE)
	@$(call download_repo,uiodma_module,linux)
	 $(call patch_apply,uiodma_module,linux)
	 $(call fbprint_b,"uiodma_module")
	 $(call pkg_make_sysroot,uiodma_module)
	 $(call pkg_prepare_build,uiodma_module)
	 krelease=$$(cat "$(KOUTDIR)/include/config/kernel.release" 2>/dev/null)
	 destdir=$(uiodma_module_PKGROOT)/usr/lib/modules/"$$krelease"/extra
	 mkdir -p "$$destdir"
	 $(MAKE) -C $(KERNEL_PATH) O=$(KOUTDIR) ARCH=arm64 CROSS_COMPILE=$(CROSS_COMPILE) \
		M=$(uiodma_module_SRC) obj-m=uiodma.o \
		ccflags-y="$(uiodma_module_CCFLAGS)" modules $(LOG_MUTE)
	 cp -f $(uiodma_module_SRC)/uiodma.ko "$$destdir"/uiodma.ko
	 $(call fbprint_d,"uiodma_module")


# Package the built kernel module into a Debian .deb using the control dir under
# src/linux/uiodma_module/debian. Requires 'make uiodma_module' to have
# populated the recipe pkgroot first.
uiodma_module_deb: uiodma_module
	@DEBDIR="$(LINUX_MODULES_DEBDIR)" bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/linux/uiodma_module
