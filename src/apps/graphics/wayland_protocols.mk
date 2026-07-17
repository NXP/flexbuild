# Copyright 2017-2024,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause
#
# wayland_protocols - Yocto-like out-of-tree build. No package dependencies;
# builds against the read-only base sysroot and installs only into its own
# pkgroot (Yocto ${D}). See include/pkgbuild.mk.

# Derive the tarball name automatically from the download URL defined in
# configs/sdk.yml (repo_wayland_protocols_url), so bumping the version only
# needs a single change in the YAML.
wayland_protocols_TARBALL := $(notdir $(repo_wayland_protocols_url))

$(eval $(call pkg_dirs,wayland_protocols))

wayland_protocols:
	@$(call dl_by_wget,wayland_protocols,$(wayland_protocols_TARBALL))
	$(call pkg_make_sysroot,wayland_protocols)
	$(call pkg_prepare_build,wayland_protocols)
	if [ ! -d "$(wayland_protocols_S)" ]; then \
		mkdir -p $(wayland_protocols_S) && \
		tar xf $(FBDIR)/dl/$(wayland_protocols_TARBALL) --strip-components=1 --wildcards -C $(wayland_protocols_S) ; \
	fi
	$(call fbprint_b,"wayland_protocols")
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
