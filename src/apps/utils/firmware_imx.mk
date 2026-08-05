# Copyright 2017-2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause
#
# firmware_imx - prebuilt firmware payload. No compilation; installed only into
# its own pkgroot (Yocto ${D}). The base sysroot is never modified.
# See include/pkgbuild.mk.

# Derive the installer name automatically from the download URL defined in
# configs/sdk.yml (repo_firmware_imx_bin_url), so bumping the version only
# needs a single change in the YAML. Strip any double quotes that parse_yaml.py
# wraps around the URL before $(notdir), otherwise the trailing quote leaks into
# the installer name and the single-quoted flock string in dl_by_wget.
firmware_imx_URL       := $(subst ",,$(repo_firmware_imx_bin_url))
firmware_imx_INSTALLER := $(notdir $(firmware_imx_URL))

$(eval $(call pkg_dirs,firmware_imx,apps/utils))

firmware_imx:
	@$(call dl_by_wget,firmware_imx_bin,$(firmware_imx_INSTALLER))
	echo Installing firmware-imx for ddr,hdmi,dp,vpu etc
	cd "$(UTILSDIR)"
	if [ ! -d "$(UTILSDIR)"/firmware_imx ]; then
		chmod +x "$(FBDIR)"/dl/$(firmware_imx_INSTALLER)
		"$(FBDIR)"/dl/$(firmware_imx_INSTALLER) --auto-accept --force $(LOG_MUTE)
		mv $(basename $(firmware_imx_INSTALLER)) firmware_imx
	fi
	cd $(UTILSDIR)/firmware_imx
	$(call pkg_prepare_build,firmware_imx)
	mkdir -p $(firmware_imx_PKGROOT)/lib/firmware/imx
	rsync -a ./firmware/ $(firmware_imx_PKGROOT)/lib/firmware/imx/  --exclude=ddr
	# for imx8
	mkdir -p $(firmware_imx_PKGROOT)/lib/firmware/amphion/vpu
	cp -f ./firmware/vpu/vpu_fw_imx8* $(firmware_imx_PKGROOT)/lib/firmware/amphion/vpu
	cp -f ./firmware/hdmi/cadence/dpfw.bin $(firmware_imx_PKGROOT)/lib/firmware
	cp -f ./firmware/hdmi/cadence/hdmirxfw.bin $(firmware_imx_PKGROOT)/lib/firmware
	cp -f ./firmware/hdmi/cadence/hdmitxfw.bin $(firmware_imx_PKGROOT)/lib/firmware
	# for imx95
	cp -f ./firmware/vpu/wave633c_codec_fw.bin $(firmware_imx_PKGROOT)/lib/firmware
	# for ls1028a
	ln -sf "$(UTILSDIR)"/firmware_imx/firmware/hdmi/cadence "$(FBOUTDIR)"/bsp/dp_fw_cadence
	$(call fbprint_d,"firmware_imx")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/utils/firmware_imx/debian. Requires 'make firmware_imx' to have
# populated the recipe pkgroot first.
firmware_imx_deb: firmware_imx
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/utils/firmware_imx
