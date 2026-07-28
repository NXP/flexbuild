# Copyright 2017-2024,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause

# GPU driver and demo test apps for Vivante GPU on i.MX and LS1028a platforms
#
# mali_imx - prebuilt binary package. No compilation; the downloaded payload is
# installed only into its own pkgroot (Yocto ${D}). The base sysroot is never
# modified; downstream recipes compose their private recipe-sysroot from base
# sysroot + this pkgroot. See include/pkgbuild.mk.

$(eval $(call pkg_dirs,mali_imx))

mali_imx:
	@$(call fbprint_b,"mali_imx ")
	mkdir -p $(GRAPHICSDIR) && cd $(GRAPHICSDIR)
	$(call dl_by_wget,mali_imx_bin,mali_imx.bin)
	if [ ! -d $(GRAPHICSDIR)/mali_imx ]; then
		chmod a+x $(FBDIR)/dl/mali_imx.bin
		$(FBDIR)/dl/mali_imx.bin --auto-accept --force $(LOG_MUTE)
		mv $(basename $(notdir $(repo_mali_imx_bin_url))) mali_imx && rm -f mali_imx.bin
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
