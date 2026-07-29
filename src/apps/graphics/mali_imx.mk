# Copyright 2017-2024,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause

# GPU driver and demo test apps for Vivante GPU on i.MX and LS1028a platforms
#
# mali_imx - prebuilt binary package. No compilation; the downloaded payload is
# installed only into its own pkgroot (Yocto ${D}). The base sysroot is never
# modified; downstream recipes compose their private recipe-sysroot from base
# sysroot + this pkgroot. See include/pkgbuild.mk.

# Derive the installer name automatically from the download URL defined in
# configs/sdk.yml (repo_mali_imx_bin_url), so bumping the version only needs a
# single change in the YAML. Strip any double quotes that parse_yaml.py wraps
# around the URL before $(notdir), otherwise the trailing quote leaks into the
# installer name and the single-quoted flock string in dl_by_wget.
mali_imx_URL       := $(subst ",,$(repo_mali_imx_bin_url))
mali_imx_INSTALLER := $(notdir $(mali_imx_URL))

$(eval $(call pkg_dirs,mali_imx))

mali_imx:
	@$(call fbprint_b,"mali_imx ")
	mkdir -p $(GRAPHICSDIR) && cd $(GRAPHICSDIR)
	$(call dl_by_wget,mali_imx_bin,$(mali_imx_INSTALLER))
	if [ ! -d $(GRAPHICSDIR)/mali_imx ]; then
		chmod a+x $(FBDIR)/dl/$(mali_imx_INSTALLER)
		$(FBDIR)/dl/$(mali_imx_INSTALLER) --auto-accept --force $(LOG_MUTE)
		mv $(basename $(mali_imx_INSTALLER)) mali_imx && rm -f $(mali_imx_INSTALLER)
	fi
	cd $(GRAPHICSDIR)/mali_imx
	$(call pkg_prepare_build,mali_imx)
	mkdir -p $(mali_imx_PKGROOT)/etc $(mali_imx_PKGROOT)/usr
	cp -af ./etc/* $(mali_imx_PKGROOT)/etc/
	cp -af ./usr/* $(mali_imx_PKGROOT)/usr/
	$(call fbprint_d,"mali_imx")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/graphics/mali_imx/debian. Requires 'make mali_imx' to have
# populated the recipe pkgroot first.
mali_imx_deb: mali_imx
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/graphics/mali_imx
