# Copyright 2020-2024,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause

# https://www.khronos.org/vulkan
# Vulkan Header files and API registry
#
# vulkan_headers - Yocto-like out-of-tree build. Header-only package with no
# package dependencies; builds against the read-only base sysroot and installs
# only into its own pkgroot (Yocto ${D}). See include/pkgbuild.mk.

$(eval $(call pkg_dirs,vulkan_headers))

vulkan_headers:
	@ $(call download_repo,vulkan_headers,apps/graphics)
	$(call patch_apply,vulkan_headers,apps/graphics)
	$(call fbprint_b,"vulkan_headers")
	$(call pkg_check_sysroot,vulkan_headers)
	$(call pkg_prepare_build,vulkan_headers)
	cmake -S $(vulkan_headers_S) -B $(vulkan_headers_B) $(LOG_MUTE)
	DESTDIR=$(vulkan_headers_PKGROOT) \
	cmake --install $(vulkan_headers_B) --prefix /usr $(LOG_MUTE)
	$(call fbprint_d,"vulkan_headers")
