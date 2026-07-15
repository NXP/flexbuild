# Copyright 2017-2024,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause
#
# wayland_protocols - Yocto-like out-of-tree build. No package dependencies;
# builds against the read-only base sysroot and installs only into its own
# pkgroot (Yocto ${D}). See include/pkgbuild.mk.

$(eval $(call pkg_dirs,wayland_protocols))

wayland_protocols:
	@$(call download_repo,wayland_protocols,apps/graphics)
	$(call patch_apply,wayland_protocols,apps/graphics)
	$(call fbprint_b,"wayland_protocols")
	$(call pkg_check_sysroot,wayland_protocols)
	$(call pkg_prepare_build,wayland_protocols)
	sed -e 's%@TARGET_CROSS@%$(CROSS_COMPILE)%g' -e 's%@STAGING_DIR@%$(wayland_protocols_SYSROOT)%g' \
	     -e 's%@DESTDIR@%$(wayland_protocols_PKGROOT)%g' $(FBDIR)/src/system/meson.cross > $(wayland_protocols_B)/meson.cross
	sed 's%@STAGING_DIR@%$(FBDIR)%g' $(FBDIR)/src/system/meson.native > $(wayland_protocols_B)/meson.native
	PKG_CONFIG_SYSROOT_DIR=$(wayland_protocols_SYSROOT) \
	meson setup $(wayland_protocols_B) $(wayland_protocols_S) \
		-Dtests=false \
		--prefix=/usr \
		--buildtype=release \
		--native-file=$(wayland_protocols_B)/meson.native \
		--cross-file=$(wayland_protocols_B)/meson.cross $(LOG_MUTE)
	DESTDIR=$(wayland_protocols_PKGROOT) ninja -C $(wayland_protocols_B) install $(LOG_MUTE)
	$(call fbprint_d,"wayland_protocols")
