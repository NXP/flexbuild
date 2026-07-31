# Copyright 2023,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause


# NXP Asynchronous Sample Rate Converter


# Derive the installer name automatically from the download URL defined in
# configs/sdk.yml (repo_imx_dspc_asrc_bin_url), so bumping the version only
# needs a single change in the YAML. Strip any double quotes that parse_yaml.py
# wraps around the URL before $(notdir), otherwise the trailing quote leaks into
# the installer name and the single-quoted flock string in dl_by_wget.
imx_dspc_asrc_URL       := $(subst ",,$(repo_imx_dspc_asrc_bin_url))
imx_dspc_asrc_INSTALLER := $(notdir $(imx_dspc_asrc_URL))

$(eval $(call pkg_dirs,imx_dspc_asrc,apps/multimedia))

imx_dspc_asrc:
	@$(call dl_by_wget,imx_dspc_asrc_bin,$(imx_dspc_asrc_INSTALLER))
	$(call pkg_make_sysroot,imx_dspc_asrc)
	$(call pkg_prepare_build,imx_dspc_asrc)
	cd $(MMDIR)
	if [ ! -d "$(imx_dspc_asrc_S)" ]; then
		chmod +x $(FBDIR)/dl/$(imx_dspc_asrc_INSTALLER)
		$(FBDIR)/dl/$(imx_dspc_asrc_INSTALLER) --auto-accept --force $(LOG_MUTE)
		mv $(basename $(imx_dspc_asrc_INSTALLER)) imx_dspc_asrc
	fi
	$(call fbprint_b,"imx_dspc_asrc")
	cd $(imx_dspc_asrc_S)
	./configure CC="$(CROSS_COMPILE)gcc --sysroot=$(imx_dspc_asrc_SYSROOT)" \
	   --enable-armv8 \
	   --libdir=/usr/lib \
	   --bindir=/unit_tests \
	   --prefix=/usr $(LOG_MUTE)
	$(MAKE) $(LOG_MUTE)
	$(MAKE) install DESTDIR=$(imx_dspc_asrc_PKGROOT) $(LOG_MUTE)
	$(call fbprint_d,"imx_dspc_asrc")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/multimedia/imx_dspc_asrc/debian. Requires 'make imx_dspc_asrc' to have
# populated the recipe pkgroot first.
imx_dspc_asrc_deb: imx_dspc_asrc
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/multimedia/imx_dspc_asrc
