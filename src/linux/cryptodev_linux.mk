# Copyright 2017-2024,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause
#
# cryptodev_linux - Yocto-like out-of-tree kernel module build.
#
# See include/pkgbuild.mk for the full description of the S/B/pkgroot/sysroot
# model. This kernel module has NO package dependencies, so it builds directly
# against the read-only base sysroot and installs only into its own pkgroot
# (Yocto ${D}).

$(eval $(call pkg_dirs,cryptodev_linux,linux))

cryptodev_linux: $(KERNEL_IMAGE)
	@$(call download_repo,cryptodev_linux,linux)
	 $(call patch_apply,cryptodev_linux,linux)
	 $(call fbprint_b,"cryptodev_linux")
	 $(call pkg_make_sysroot,cryptodev_linux)
	 $(call pkg_prepare_build,cryptodev_linux)
	 export KERNEL_MAKE_OPTS="-lcrypto"
	 $(MAKE) KERNEL_DIR=$(KERNEL_PATH) O=$(KOUTDIR) \
		-C $(cryptodev_linux_S) $(LOG_MUTE)
	 $(MAKE) install KERNEL_DIR=$(KERNEL_PATH) O=$(KOUTDIR) INSTALL_MOD_PATH=$(cryptodev_linux_PKGROOT) \
		-C $(cryptodev_linux_S) $(LOG_MUTE)
	 $(call fbprint_d,"cryptodev_linux")

# Package the built kernel module into a Debian .deb using the control dir under
# src/linux/cryptodev_linux/debian. Requires 'make cryptodev_linux' to have
# populated the recipe pkgroot first.
cryptodev_linux_deb: cryptodev_linux
	@DEBDIR="$(LINUX_MODULES_DEBDIR)" bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/linux/cryptodev_linux $(socfamily)
