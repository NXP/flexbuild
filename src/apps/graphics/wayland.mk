# Copyright 2017-2024,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause
#
# wayland - Yocto-like out-of-tree build. No package dependencies; builds
# against the read-only base sysroot and installs only into its own pkgroot
# (Yocto ${D}). See include/pkgbuild.mk.

$(eval $(call pkg_dirs,wayland))

wayland:
	@$(call download_repo,wayland,apps/graphics,git)
	 $(call patch_apply,wayland,apps/graphics)
	 $(call fbprint_b,"wayland")
	 $(call pkg_check_sysroot,wayland)
	 $(call pkg_prepare_build,wayland)
	 export CC="$(CROSS_COMPILE)gcc --sysroot=$(wayland_SYSROOT)"
	 export PKG_CONFIG_SYSROOT_DIR=$(wayland_SYSROOT)
	 export PKG_CONFIG_LIBDIR=$(wayland_SYSROOT)/usr/lib/aarch64-linux-gnu/pkgconfig
	 sed -e 's%@TARGET_CROSS@%$(CROSS_COMPILE)%g' -e 's%@TARGET_ARCH@%aarch64%g' \
	     -e 's%@TARGET_CPU@%cortex-a72%g' -e 's%@TARGET_ENDIAN@%little%g' -e 's%@STAGING_DIR@%$(wayland_SYSROOT)%g' \
	     $(FBDIR)/src/system/meson.cross > $(wayland_B)/meson.cross
	 meson setup $(wayland_B) $(wayland_S) \
		-Ddocumentation=false \
		-Dtests=false \
		-Dc_args="-I$(wayland_SYSROOT)/usr/include" \
		-Dc_link_args="-L$(wayland_SYSROOT)/lib/aarch64-linux-gnu" \
		--prefix=/usr \
		--buildtype=release \
		--cross-file=$(wayland_B)/meson.cross $(LOG_MUTE)
	 DESTDIR=$(wayland_PKGROOT) ninja -C $(wayland_B) install $(LOG_MUTE)
	 $(call fbprint_d,"wayland")
