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


# Derive the installer name automatically from the download URL defined in
# configs/sdk.yml (repo_imx_dsp_bin_url), so bumping the version only needs a
# single change in the YAML. Strip any double quotes that parse_yaml.py wraps
# around the URL before $(notdir), otherwise the trailing quote leaks into the
# installer name and the single-quoted flock string in dl_by_wget.
imx_dsp_URL       := $(subst ",,$(repo_imx_dsp_bin_url))
imx_dsp_INSTALLER := $(notdir $(imx_dsp_URL))

$(eval $(call pkg_dirs,imx_dsp,apps/multimedia))

imx_dsp:
	@$(call dl_by_wget,imx_dsp_bin,$(imx_dsp_INSTALLER))
	$(call pkg_make_sysroot,imx_dsp)
	$(call pkg_prepare_build,imx_dsp)
	cd $(MMDIR)
	if [ ! -d "$(imx_dsp_S)" ]; then
		chmod +x $(FBDIR)/dl/$(imx_dsp_INSTALLER)
		$(FBDIR)/dl/$(imx_dsp_INSTALLER) --auto-accept --force $(LOG_MUTE)
		mv $(basename $(imx_dsp_INSTALLER)) imx_dsp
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

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/multimedia/imx_dsp/debian. Requires 'make imx_dsp' to have
# populated the recipe pkgroot first.
imx_dsp_deb: imx_dsp
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/multimedia/imx_dsp
