# Copyright 2017-2024,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause

# GPU driver and demo test apps for Vivante GPU on i.MX and LS1028a platforms
#
# gpu_viv - prebuilt binary package. No compilation; the downloaded payload is
# installed only into its own pkgroot (Yocto ${D}). The base sysroot is never
# modified; downstream recipes compose their private recipe-sysroot from base
# sysroot + this pkgroot. See include/pkgbuild.mk.

$(eval $(call pkg_dirs,gpu_viv))

gpu_viv:
	@$(call dl_by_wget,gpu_viv_bin,gpu_viv.bin)
	cd $(GRAPHICSDIR)
	if [ ! -d "$(GRAPHICSDIR)"/gpu_viv ]; then
		chmod +x $(FBDIR)/dl/gpu_viv.bin
		$(FBDIR)/dl/gpu_viv.bin --auto-accept --force $(LOG_MUTE)
		mv $(basename $(notdir $(repo_gpu_viv_bin_url))) gpu_viv
	fi
	$(call fbprint_b,"gpu_viv ")
	cd $(GRAPHICSDIR)/gpu_viv
	$(call pkg_prepare_build,gpu_viv)
	cp -fa gpu-core/* $(gpu_viv_PKGROOT)/
	ln -sf libvulkan_VSI.so $(gpu_viv_PKGROOT)/usr/lib/libvulkan.so.1
	ln -sf libvulkan.so.1 $(gpu_viv_PKGROOT)/usr/lib/libvulkan.so
	rm -f $(gpu_viv_PKGROOT)/usr/lib/libGL.so*
	if [ -d gpu-tools ]; then cp -af gpu-tools/gmem-info/usr $(gpu_viv_PKGROOT)/; fi
	if [ -d gpu-demos ]; then cp -af gpu-demos/opt $(gpu_viv_PKGROOT)/; fi
	$(call fbprint_d,"gpu_viv")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/graphics/gpu_viv/debian. Requires 'make gpu_viv' to have
# populated the recipe pkgroot first.
gpu_viv_deb: gpu_viv
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/graphics/gpu_viv
