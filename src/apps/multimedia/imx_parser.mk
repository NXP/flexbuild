# Copyright 2021-2024,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause


# iMX multimedia parser libs
#
# Built from source (git) instead of the prebuilt .bin release, following the
# meta-imx recipe imx-parser_git.bb / imx-parser.inc. Upstream uses meson and
# has no package dependencies, so it builds directly against the read-only base
# sysroot (like libdrm) and installs only into its own pkgroot (Yocto ${D}).
# See include/pkgbuild.mk.

$(eval $(call pkg_dirs,imx_parser,apps/multimedia))

imx_parser:
	@$(call download_repo,imx_parser,apps/multimedia,submod)
	$(call patch_apply,imx_parser,apps/multimedia)
	$(call fbprint_b,"imx_parser")
	# The base sysroot must always exist and must not be modified by the build.
	$(call pkg_make_sysroot,imx_parser)
	# Out-of-tree: clean build dir + pkgroot, generate the cross file in B,
	# never inside the (read-only) source tree.
	$(call pkg_prepare_build,imx_parser)
	sed -e 's%@TARGET_CROSS@%$(CROSS_COMPILE)%g' -e 's%@STAGING_DIR@%$(imx_parser_SYSROOT)%g' \
	    -e 's%@DESTDIR@%$(imx_parser_PKGROOT)%g' $(FBDIR)/src/system/meson.cross > $(imx_parser_B)/meson.cross
	# meson takes the source dir (S) and build dir (B) explicitly => out-of-tree.
	# The project sets werror=true in default_options, and imx-parser.inc adds
	# -Wno-error for the pointer/int cast warnings that otherwise break the
	# aarch64 build; carry the same flags via -Dc_args so the build matches the
	# recipe.
	PYTHONNOUSERSITE=y PKG_CONFIG_SYSROOT_DIR=$(imx_parser_SYSROOT) \
	meson setup $(imx_parser_B) $(imx_parser_S) \
		--cross-file=$(imx_parser_B)/meson.cross \
		--prefix=/usr \
		-Dc_args="-Wno-error=pointer-to-int-cast -Wno-error=int-to-pointer-cast" \
		--buildtype=release $(LOG_MUTE)
	# Install into the per-recipe pkgroot (Yocto ${D}) only. The base sysroot
	# stays read-only and untouched.
	PYTHONNOUSERSITE=y DESTDIR=$(imx_parser_PKGROOT) \
	ninja install -C $(imx_parser_B) $(LOG_MUTE)
	$(call fbprint_d,"imx_parser")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/multimedia/imx_parser/debian. Requires 'make imx_parser' to have
# populated the recipe pkgroot first.
imx_parser_deb: imx_parser
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/multimedia/imx_parser
