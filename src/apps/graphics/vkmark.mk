# Copyright 2023-2024,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause

# vkmark is an extensible Vulkan benchmarking suite with targeted, configurable scenes

# DEPENDS: libvulkan1 libassimp-dev libglm-dev
#
# Yocto-like out-of-tree build. DEPENDS: vulkan_headers plus the Vivante GPU
# stack (gpu_viv) that provides the Vulkan runtime libs. Builds against a
# PRIVATE recipe-sysroot = base sysroot + dependency pkgroots and installs only
# into its own pkgroot (Yocto ${D}). The base sysroot is never modified.
# See include/pkgbuild.mk.

$(eval $(call pkg_dirs,vkmark))
# Dependent recipe: use a private recipe-sysroot assembled from base + deps.
vkmark_SYSROOT := $(PKG_WORK_DIR)/vkmark/recipe-sysroot

vkmark: vulkan_headers gpu_viv
	@$(call download_repo,vkmark,apps/graphics)
	 $(call patch_apply,vkmark,apps/graphics)
	 $(call fbprint_b,"vkmark")
	 $(call pkg_make_sysroot,vkmark,vulkan_headers gpu_viv)
	 $(call pkg_prepare_build,vkmark)
	 [ `hostname` = fbdebian ] && export PKG_CONFIG_SYSROOT_DIR="" || true
	 sed -e 's%@TARGET_CROSS@%$(CROSS_COMPILE)%g' -e 's%@STAGING_DIR@%$(vkmark_SYSROOT)%g' \
	     -e 's%@DESTDIR@%$(vkmark_PKGROOT)%g' $(FBDIR)/src/system/meson.cross > $(vkmark_B)/meson.cross
	 rm -f $(vkmark_SYSROOT)/usr/lib/aarch64-linux-gnu/libvulkan.so
	 meson setup $(vkmark_B) $(vkmark_S) \
		--cross-file=$(vkmark_B)/meson.cross \
		--prefix=/usr \
		--buildtype=release \
		-Dc_args="-I$(vkmark_SYSROOT)/usr/include/vulkan" $(LOG_MUTE)
	 DESTDIR=$(vkmark_PKGROOT) ninja install -C $(vkmark_B) $(LOG_MUTE)
	 $(call fbprint_d,"vkmark")
