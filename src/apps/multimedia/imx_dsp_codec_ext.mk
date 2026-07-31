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


# Derive the installer name automatically from the download URL defined in
# configs/sdk.yml (repo_imx_dsp_codec_ext_bin_url), so bumping the version only
# needs a single change in the YAML. Strip any double quotes that parse_yaml.py
# wraps around the URL before $(notdir), otherwise the trailing quote leaks into
# the installer name and the single-quoted flock string in dl_by_wget.
imx_dsp_codec_ext_URL       := $(subst ",,$(repo_imx_dsp_codec_ext_bin_url))
imx_dsp_codec_ext_INSTALLER := $(notdir $(imx_dsp_codec_ext_URL))

$(eval $(call pkg_dirs,imx_dsp_codec_ext,apps/multimedia))

imx_dsp_codec_ext:
	@$(call dl_by_wget,imx_dsp_codec_ext_bin,$(imx_dsp_codec_ext_INSTALLER))
	$(call pkg_make_sysroot,imx_dsp_codec_ext)
	$(call pkg_prepare_build,imx_dsp_codec_ext)
	cd $(MMDIR)
	if [ ! -d "$(imx_dsp_codec_ext_S)" ]; then
		chmod +x $(FBDIR)/dl/$(imx_dsp_codec_ext_INSTALLER)
		$(FBDIR)/dl/$(imx_dsp_codec_ext_INSTALLER) --auto-accept --force $(LOG_MUTE)
		mv $(basename $(imx_dsp_codec_ext_INSTALLER)) imx_dsp_codec_ext
	fi
	$(call fbprint_b,"imx_dsp_codec_ext")
	cd $(imx_dsp_codec_ext_S)
	./configure CC="$(CROSS_COMPILE)gcc --sysroot=$(imx_dsp_codec_ext_SYSROOT)" \
	   $(EXTRA_CONF) \
	   --prefix=/usr $(LOG_MUTE)
	$(MAKE) $(LOG_MUTE)
	$(MAKE) install DESTDIR=$(imx_dsp_codec_ext_PKGROOT) $(LOG_MUTE)
	$(call fbprint_d,"imx_dsp_codec_ext")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/multimedia/imx_dsp_codec_ext/debian. Requires 'make imx_dsp_codec_ext' to have
# populated the recipe pkgroot first.
imx_dsp_codec_ext_deb: imx_dsp_codec_ext
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/multimedia/imx_dsp_codec_ext
