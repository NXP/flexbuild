# Copyright 2017-2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause
#
# imx_firmware - prebuilt WIFI/BT firmware payload. No compilation; installed
# only into its own pkgroot (Yocto ${D}). The base sysroot is never modified.
# See include/pkgbuild.mk.

$(eval $(call pkg_dirs,imx_firmware,apps/utils))

imx_firmware:
	@$(call download_repo,imx_firmware,apps/utils)
	 $(call patch_apply,imx_firmware,apps/utils)
	 $(call pkg_prepare_build,imx_firmware)
	 cd $(UTILSDIR)/imx_firmware
	 mkdir -p $(imx_firmware_PKGROOT)/lib/firmware/nxp $(LOG_MUTE)
	 echo Installing NXP WIFI/BT firmware
	 cp -f $(UTILSDIR)/imx_firmware/FwImage_*/* $(imx_firmware_PKGROOT)/lib/firmware/nxp 2>/dev/null || true
	 cp -f $(UTILSDIR)/imx_firmware/mfguart/*.bin $(imx_firmware_PKGROOT)/lib/firmware/nxp
	 cp -f $(UTILSDIR)/imx_firmware/wifi_mod_para.conf $(imx_firmware_PKGROOT)/lib/firmware/nxp
	 $(call fbprint_d,"imx_firmware")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/utils/imx_firmware/debian. Requires 'make imx_firmware' to have
# populated the recipe pkgroot first.
imx_firmware_deb: imx_firmware
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/utils/imx_firmware
