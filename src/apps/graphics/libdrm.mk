# Copyright 2017-2024,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause
#
# libdrm - Yocto-like out-of-tree build (reference template).
#
# See include/pkgbuild.mk for the full description of the S/B/pkgroot/sysroot
# model. libdrm has NO package dependencies, so it builds directly against the
# read-only base sysroot and installs only into its own pkgroot (Yocto ${D}).

# Define the standard per-recipe directories: libdrm_S, libdrm_B,
# libdrm_PKGROOT, libdrm_SYSROOT (defaults to the read-only BASE_SYSROOT).
$(eval $(call pkg_dirs,libdrm))

libdrm:
	@$(call download_repo,libdrm,apps/graphics)
	 $(call patch_apply,libdrm,apps/graphics)
	 $(call fbprint_b,"libdrm")
	 # The base sysroot must always exist and must not be modified by the build.
	 $(call pkg_make_sysroot,libdrm)
	 # Out-of-tree: clean build dir + pkgroot, generate the cross file in B,
	 # never inside the (read-only) source tree.
	 $(call pkg_prepare_build,libdrm)
	 sed -e 's%@TARGET_CROSS@%$(CROSS_COMPILE)%g' -e 's%@STAGING_DIR@%$(libdrm_SYSROOT)%g' \
	     -e 's%@DESTDIR@%$(libdrm_PKGROOT)%g' $(FBDIR)/src/system/meson.cross > $(libdrm_B)/meson.cross
	 # meson takes the source dir (S) and build dir (B) explicitly => out-of-tree.
	 PYTHONNOUSERSITE=y PKG_CONFIG_SYSROOT_DIR=$(libdrm_SYSROOT) \
	 meson setup $(libdrm_B) $(libdrm_S) \
		--cross-file=$(libdrm_B)/meson.cross \
		--prefix=/usr \
		--default-library=shared --buildtype=release \
		-Damdgpu=enabled \
		-Dcairo-tests=disabled \
		-Detnaviv=enabled \
		-Dexynos=disabled \
		-Dfreedreno=enabled \
		-Dfreedreno-kgsl=false \
		-Dinstall-test-programs=true \
		-Dintel=enabled \
		-Dman-pages=disabled \
		-Dnouveau=enabled \
		-Domap=enabled \
		-Dradeon=enabled \
		-Dtegra=disabled \
		-Dtests=true \
		-Dudev=false \
		-Dvalgrind=disabled \
		-Dvc4=enabled \
		-Dvivante=true \
		-Dvmwgfx=enabled \
		-Dc_link_args="-pthread" $(LOG_MUTE)
	 # Install into the per-recipe pkgroot (Yocto ${D}) only. The base sysroot
	 # stays read-only and untouched; there is no shared apps staging dir.
	 PYTHONNOUSERSITE=y DESTDIR=$(libdrm_PKGROOT) \
	 ninja install -C $(libdrm_B) $(LOG_MUTE)
	 $(call fbprint_d,"libdrm")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/graphics/libdrm/debian. Requires 'make libdrm' to have
# populated the recipe pkgroot first.
libdrm_deb: libdrm
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/graphics/libdrm
