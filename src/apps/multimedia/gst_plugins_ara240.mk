# Copyright 2026 NXP
#
# SPDX-License-Identifier: LGPL-2.1-or-later
#
# gst_plugins_ara240 - GStreamer plugin (libgstdvInf.so) that runs Ara240 DNPU
# hardware-accelerated inference inside GStreamer multimedia pipelines.
#
# Mirrors the Yocto recipe (meta-nxp-ara: recipes-multimedia/
# gstreamer-plugins-ara240), a CMake C++ plugin that links against the Ara-2
# SDK (imx_nxp_ara2) for libara_vision_inference and libaraclient, plus the
# GStreamer stack (gstreamer, gst_plugins_base). The Ara-2 SDK libs come from
# the imx_nxp_ara2 pkgroot (usr/lib) and its headers from usr/include/sdk_ara,
# so INSTALL_ARA_LIBS is kept OFF - only libgstdvInf.so is packaged here.
# See include/pkgbuild.mk.

GST_ARA240_DEPS := imx_nxp_ara2 gstreamer gst_plugins_base libdrm

$(eval $(call pkg_dirs,gst_plugins_ara240,apps/multimedia,$(GST_ARA240_DEPS)))

# pkg-config search path inside the recipe-sysroot: the GStreamer .pc files
# land under usr/lib/pkgconfig while the base-sysroot .pc files are under the
# multiarch usr/lib/aarch64-linux-gnu/pkgconfig and usr/share/pkgconfig dirs.
GST_ARA240_PKGCFG := $(gst_plugins_ara240_SYSROOT)/usr/lib/pkgconfig:$(gst_plugins_ara240_SYSROOT)/usr/lib/aarch64-linux-gnu/pkgconfig:$(gst_plugins_ara240_SYSROOT)/usr/share/pkgconfig

gst_plugins_ara240: $(GST_ARA240_DEPS)
	@$(call download_repo,gst_plugins_ara240,apps/multimedia)
	 $(call patch_apply,gst_plugins_ara240,apps/multimedia)
	 $(call pkg_make_sysroot,gst_plugins_ara240,$(GST_ARA240_DEPS))
	 $(call pkg_prepare_build,gst_plugins_ara240)
	 $(call fbprint_b,"gst_plugins_ara240")
	 export CC="$(CROSS_COMPILE)gcc --sysroot=$(gst_plugins_ara240_SYSROOT)"
	 export CXX="$(CROSS_COMPILE)g++ --sysroot=$(gst_plugins_ara240_SYSROOT)"
	 export PKG_CONFIG_SYSROOT_DIR="$(gst_plugins_ara240_SYSROOT)"
	 export PKG_CONFIG_LIBDIR="$(GST_ARA240_PKGCFG)"
	 QEMU_LD_PREFIX=$(gst_plugins_ara240_SYSROOT) \
		cmake \
		-S $(gst_plugins_ara240_S) \
		-B $(gst_plugins_ara240_B) \
		-D CMAKE_BUILD_TYPE=Release \
		-D CMAKE_INSTALL_PREFIX=/usr \
		-D INSTALL_ARA_LIBS=OFF \
		-D KINARA_SDK_ROOT="$(gst_plugins_ara240_SYSROOT)" \
		-D ARA_SDK_LIB_DIR="$(gst_plugins_ara240_SYSROOT)/usr/lib" \
		-D ARA_SDK_INCLUDE_DIR="$(gst_plugins_ara240_SYSROOT)/usr/include/sdk_ara" \
		-D CMAKE_SYSROOT="$(gst_plugins_ara240_SYSROOT)" $(LOG_MUTE)
	 QEMU_LD_PREFIX=$(gst_plugins_ara240_SYSROOT) \
		cmake --build $(gst_plugins_ara240_B) $(LOG_MUTE)
	 DESTDIR=$(gst_plugins_ara240_PKGROOT) cmake --install $(gst_plugins_ara240_B) $(LOG_MUTE)
	 $(call fbprint_d,"gst_plugins_ara240")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/multimedia/gst_plugins_ara240/debian. Requires 'make
# gst_plugins_ara240' to have populated the recipe pkgroot first.
gst_plugins_ara240_deb: gst_plugins_ara240
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/multimedia/gst_plugins_ara240
