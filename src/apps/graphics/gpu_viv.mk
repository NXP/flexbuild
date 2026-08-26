# Copyright 2017-2024,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause

# GPU driver and demo test apps for Vivante GPU on i.MX and LS1028a platforms
#
# gpu_viv - prebuilt binary package. No compilation; the downloaded payload is
# installed only into its own pkgroot (Yocto ${D}). The base sysroot is never
# modified; downstream recipes compose their private recipe-sysroot from base
# sysroot + this pkgroot. See include/pkgbuild.mk.

# Derive the installer name automatically from the download URL defined in
# configs/sdk.yml (repo_gpu_viv_bin_url), so bumping the version only needs a
# single change in the YAML. Strip any double quotes that parse_yaml.py wraps
# around the URL before $(notdir), otherwise the trailing quote leaks into the
# installer name and the single-quoted flock string in dl_by_wget.
gpu_viv_URL       := $(subst ",,$(repo_gpu_viv_bin_url))
gpu_viv_INSTALLER := $(notdir $(gpu_viv_URL))

$(eval $(call pkg_dirs,gpu_viv))

gpu_viv:
	@$(call dl_by_wget,gpu_viv_bin,$(gpu_viv_INSTALLER))
	cd $(GRAPHICSDIR)
	if [ ! -d "$(GRAPHICSDIR)"/gpu_viv ]; then
		chmod +x $(FBDIR)/dl/$(gpu_viv_INSTALLER)
		$(FBDIR)/dl/$(gpu_viv_INSTALLER) --auto-accept --force $(LOG_MUTE)
		mv $(basename $(gpu_viv_INSTALLER)) gpu_viv
	fi
	$(call fbprint_b,"gpu_viv ")
	cd $(GRAPHICSDIR)/gpu_viv
	$(call pkg_prepare_build,gpu_viv)
	cp -fa gpu-core/* $(gpu_viv_PKGROOT)/
	ln -sf libvulkan_VSI.so $(gpu_viv_PKGROOT)/usr/lib/libvulkan.so.1
	ln -sf libvulkan.so.1 $(gpu_viv_PKGROOT)/usr/lib/libvulkan.so
	rm -f $(gpu_viv_PKGROOT)/usr/lib/libGL.so*
	# The Vulkan headers under usr/include/vulkan are owned by the
	# vulkan-headers package. Drop the copies staged by gpu-viv to avoid a
	# dpkg file-overwrite conflict between gpu-viv-imx8 and vulkan-headers.
	# gpu-viv still keeps the Vivante-specific headers (cl_viv_vx_ext.h, VX/,
	# CL/) needed for online VX shader compilation.
	rm -rf $(gpu_viv_PKGROOT)/usr/include/vulkan
	rm -f $(gpu_viv_PKGROOT)/usr/include/vulkan.h
	rm -f $(gpu_viv_PKGROOT)/usr/include/vulkan.hpp

	if [ -d gpu-tools ]; then cp -af gpu-tools/gmem-info/usr $(gpu_viv_PKGROOT)/; fi
	if [ -d gpu-demos ]; then cp -af gpu-demos/opt $(gpu_viv_PKGROOT)/; fi
	$(call fbprint_d,"gpu_viv")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/graphics/gpu_viv/debian. Requires 'make gpu_viv' to have
# populated the recipe pkgroot first.
gpu_viv_deb: gpu_viv
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/graphics/gpu_viv
