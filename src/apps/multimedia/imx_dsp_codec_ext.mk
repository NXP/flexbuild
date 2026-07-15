# Copyright 2023,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause


# i.MX DSP Codec Wrapper and Lib for mx8mp, mx8qm, mx8qxp, mx8dx, mx8ulp


ifeq ($(CONFIG_SOC_IMX8M),y)
  EXTRA_CONF = --enable-imx8m
else ifeq ($(CONFIG_SOC_IMX8QMMEK),y)
  EXTRA_CONF = --enable-imx8qmqxp
else
  EXTRA_CONF =
endif


$(eval $(call pkg_dirs,imx_dsp_codec_ext,apps/multimedia))

imx_dsp_codec_ext:
	@$(call dl_by_wget,imx_dsp_codec_ext_bin,imx_dsp_codec_ext.bin)
	$(call pkg_check_sysroot,imx_dsp_codec_ext)
	$(call pkg_prepare_build,imx_dsp_codec_ext)
	cd $(MMDIR)
	if [ ! -d "$(imx_dsp_codec_ext_S)" ]; then
		chmod +x $(FBDIR)/dl/imx_dsp_codec_ext.bin
		$(FBDIR)/dl/imx_dsp_codec_ext.bin --auto-accept --force $(LOG_MUTE)
		mv $(basename $(notdir $(repo_imx_dsp_codec_ext_bin_url))) imx_dsp_codec_ext
	fi
	$(call fbprint_b,"imx_dsp_codec_ext")
	cd $(imx_dsp_codec_ext_S)
	./configure CC="$(CROSS_COMPILE)gcc --sysroot=$(imx_dsp_codec_ext_SYSROOT)" \
	   $(EXTRA_CONF) \
	   --prefix=/usr $(LOG_MUTE)
	$(MAKE) $(LOG_MUTE)
	$(MAKE) install DESTDIR=$(imx_dsp_codec_ext_PKGROOT) $(LOG_MUTE)
	$(call fbprint_d,"imx_dsp_codec_ext")
