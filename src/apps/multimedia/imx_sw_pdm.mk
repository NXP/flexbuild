# Copyright 2021-2023,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause


# NXP PDM to PCM Software Decimation SIMD Library


$(eval $(call pkg_dirs,imx_sw_pdm,apps/multimedia))

imx_sw_pdm:
	@$(call dl_by_wget,imx_sw_pdm_bin,imx_sw_pdm.bin)
	$(call pkg_check_sysroot,imx_sw_pdm)
	$(call pkg_prepare_build,imx_sw_pdm)
	cd $(MMDIR)
	if [ ! -d "$(imx_sw_pdm_S)" ]; then
		chmod +x $(FBDIR)/dl/imx_sw_pdm.bin
		$(FBDIR)/dl/imx_sw_pdm.bin --auto-accept --force $(LOG_MUTE)
		mv $(basename $(notdir $(repo_imx_sw_pdm_bin_url))) imx_sw_pdm
	fi
	$(call fbprint_b,"imx_sw_pdm")
	cd $(imx_sw_pdm_S)
	./configure CC=aarch64-linux-gnu-gcc \
	   --enable-armv8 \
	   --prefix=/usr $(LOG_MUTE)
	$(MAKE) $(LOG_MUTE)
	$(MAKE) install DESTDIR=$(imx_sw_pdm_PKGROOT) $(LOG_MUTE)
	$(call fbprint_d,"imx_sw_pdm")
