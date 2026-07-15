# Copyright 2017-2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause
#
# firmware_imx - prebuilt firmware payload. No compilation; installed only into
# its own pkgroot (Yocto ${D}). The base sysroot is never modified.
# See include/pkgbuild.mk.

$(eval $(call pkg_dirs,firmware_imx,apps/utils))

firmware_imx:
	@$(call dl_by_wget,firmware_imx_bin,firmware_imx.bin)
	echo Installing firmware-imx for ddr,hdmi,dp,vpu etc
	cd "$(UTILSDIR)"
	if [ ! -d "$(UTILSDIR)"/firmware_imx ]; then
		chmod +x "$(FBDIR)"/dl/firmware_imx.bin
		"$(FBDIR)"/dl/firmware_imx.bin --auto-accept --force $(LOG_MUTE)
		mv $(basename $(notdir $(repo_firmware_imx_bin_url))) firmware_imx
	fi
	cd $(UTILSDIR)/firmware_imx
	$(call pkg_prepare_build,firmware_imx)
	mkdir -p $(firmware_imx_PKGROOT)/lib/firmware/imx
	rsync -a ./firmware/ $(firmware_imx_PKGROOT)/lib/firmware/imx/  --exclude=ddr
	if [ "$(CONFIG_SOC_IMX8)" = "y" ]; then
		mkdir -p $(firmware_imx_PKGROOT)/lib/firmware/amphion/vpu
		cp -f ./firmware/vpu/vpu_fw_imx8* $(firmware_imx_PKGROOT)/lib/firmware/amphion/vpu
	elif [ "$(CONFIG_SOC_IMX95)" = "y" ]; then
		cp -f ./firmware/vpu/wave633c_codec_fw.bin $(firmware_imx_PKGROOT)/lib/firmware
	elif [ "$(CONFIG_SOC_LS1028ARDB)" = "y" ]; then
		ln -sf "$(UTILSDIR)"/firmware_imx/firmware/hdmi/cadence "$(FBOUTDIR)"/bsp/dp_fw_cadence
	fi
	$(call fbprint_d,"firmware_imx")
