# Copyright 2023,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause


# i.MX DSP Wrapper, Firmware Binary, Codec Libraries for mx8mp, mx8qm, mx8qxp, mx8dx, mx8ulp


ifeq ($(CONFIG_SOC_IMX8M),y)
  HIFI4_PLATFORM = imx8mp
else ifeq ($(CONFIG_SOC_IMX8QMMEK),y)
  HIFI4_PLATFORM = imx8qmqxp
else
 $(error platform is not supported.)
endif


$(eval $(call pkg_dirs,imx_dsp,apps/multimedia))

imx_dsp:
	@$(call dl_by_wget,imx_dsp_bin,imx_dsp.bin)
	$(call pkg_check_sysroot,imx_dsp)
	$(call pkg_prepare_build,imx_dsp)
	cd $(MMDIR)
	if [ ! -d "$(imx_dsp_S)" ]; then
		chmod +x $(FBDIR)/dl/imx_dsp.bin
		$(FBDIR)/dl/imx_dsp.bin --auto-accept --force $(LOG_MUTE)
		mv $(basename $(notdir $(repo_imx_dsp_bin_url))) imx_dsp
	fi
	$(call fbprint_b,"imx_dsp")
	cd $(imx_dsp_S)
	./configure CC=aarch64-linux-gnu-gcc \
	   --bindir=/unit_tests \
	   --datadir=/lib/firmware \
	   --enable-armv8 \
	   --prefix=/usr $(LOG_MUTE)
	export DESTDIR=$(imx_dsp_PKGROOT)
	$(MAKE) $(LOG_MUTE)
	$(MAKE) install $(LOG_MUTE)
	ln -sf hifi4_$(HIFI4_PLATFORM).bin $(imx_dsp_PKGROOT)/lib/firmware/imx/dsp/hifi4.bin
	$(call fbprint_d,"imx_dsp")
