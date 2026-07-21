# Copyright 2021-2024,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause
#
# nxp_wlan_bt - Yocto-like out-of-tree kernel module build.
#
# NXP WiFi + Bluetooth SDK for IW612, W8997, W8987, W9098, etc
# https://www.nxp.com/products/wireless/wi-fi-plus-bluetooth
#
# See include/pkgbuild.mk for the full description of the S/B/pkgroot/sysroot
# model. This kernel module has NO package dependencies, so it builds directly
# against the read-only base sysroot and installs only into its own pkgroot
# (Yocto ${D}).

$(eval $(call pkg_dirs,nxp_wlan_bt,linux))

nxp_wlan_bt: $(KERNEL_IMAGE)
	@$(call download_repo,nxp_wlan_bt,linux)
	 $(call patch_apply,nxp_wlan_bt,linux)
	 $(call fbprint_b,"nxp_wlan_bt")
	 $(call pkg_make_sysroot,nxp_wlan_bt)
	 $(call pkg_prepare_build,nxp_wlan_bt)
	 export INSTALL_MOD_PATH=$(nxp_wlan_bt_PKGROOT)
	 cd $(nxp_wlan_bt_S)
	 krelease=$$(cat "$(KOUTDIR)/include/config/kernel.release" 2>/dev/null)
	 mkdir -p $(nxp_wlan_bt_PKGROOT)/lib/modules/"$$krelease"/updates
	 $(MAKE) build KERNELDIR=$(KERNEL_PATH) O=$(KOUTDIR) -C $(nxp_wlan_bt_S) \
		BINDIR=$(nxp_wlan_bt_PKGROOT)/lib/modules/"$$krelease"/updates $(LOG_MUTE)
	 rm -f $(nxp_wlan_bt_PKGROOT)/lib/modules/"$$krelease"/updates/README
	 $(call fbprint_d,"nxp_wlan_bt")
