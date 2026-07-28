# Copyright 2021-2023,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause


# Sample program to monitor i.MX GPU performance data
#
# Yocto-like out-of-tree build. DEPENDS: libgpuperfcnt. Builds against a
# PRIVATE recipe-sysroot = base sysroot + libgpuperfcnt pkgroot and installs
# only into its own pkgroot (Yocto ${D}). The base sysroot is never modified.
# See include/pkgbuild.mk.

$(eval $(call pkg_dirs,gputop))
# Dependent recipe: use a private recipe-sysroot assembled from base + deps.

gputop: libgpuperfcnt
	@ $(call download_repo,gputop,apps/graphics)
	$(call patch_apply,gputop,apps/graphics)
	$(call fbprint_b,"gputop")
	$(call pkg_make_sysroot,gputop,libgpuperfcnt)
	$(call pkg_prepare_build,gputop)
	export CC="$(CROSS_COMPILE)gcc --sysroot=$(gputop_SYSROOT)"
	cmake -S $(gputop_S) -B $(gputop_B) \
	       -DCMAKE_TOOLCHAIN_FILE=$(gputop_S)/cmake/OEToolchainConfig.cmake \
	       -DGPUPERFCNT_INCLUDE_PATH=$(gputop_SYSROOT)/usr/local/include \
	       -DGPUPERFCNT_LIB_PATH=$(gputop_SYSROOT)/usr/local/lib $(LOG_MUTE)
	$(MAKE) -C $(gputop_B) $(LOG_MUTE)
	DESTDIR=$(gputop_PKGROOT) $(MAKE) -C $(gputop_B) install $(LOG_MUTE)
	mkdir -p $(gputop_PKGROOT)/usr/local/share/man/man8/
	install -m 0444 $(gputop_S)/man/* $(gputop_PKGROOT)/usr/local/share/man/man8/
	$(call fbprint_d,"gputop")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/graphics/gputop/debian. Requires 'make gputop' to have
# populated the recipe pkgroot first.
gputop_deb: gputop
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/graphics/gputop
