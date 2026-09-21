# Copyright 2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause
#
# ara2_vision_examples - NXP Ara-2 vision examples for i.MX processors with the
# Ara240 DNPU. Real-time video processing with AI/ML inference (object
# detection, classification, pose estimation, semantic segmentation).
#
# Mirrors the Yocto recipe (meta-nxp-demo-experience:
# recipes-examples/imx-ara2-vision-examples/imx-ara2-vision-examples_1.1.0.bb),
# which inherits cmake pkgconfig and builds the multistream-gstreamer YOLO app,
# then overlays the prebuilt usr/ tree shipped in the source.
#
# The CMake source is the multistream-gstreamer subdir. It depends on the Ara-2
# SDK (imx_nxp_ara2) for the sdk_ara headers and libaraclient, plus the
# GStreamer stack (gstreamer, gst_plugins_base) and libdrm which are composed
# into the private recipe-sysroot. cairo and gtk+-3.0 come from the base
# sysroot. See include/pkgbuild.mk.

ARA2_VISION_APP_DIR := tasks/object-detection/yolo/multistream-gstreamer

ARA2_VISION_DEPS := imx_nxp_ara2 gstreamer gst_plugins_base libdrm

$(eval $(call pkg_dirs,ara2_vision_examples,apps/gopoint,$(ARA2_VISION_DEPS)))

# pkg-config search path inside the recipe-sysroot: the GStreamer .pc files
# land under usr/lib/pkgconfig while the base-sysroot .pc files are under the
# multiarch usr/lib/aarch64-linux-gnu/pkgconfig and usr/share/pkgconfig dirs.
ARA2_VISION_PKGCFG := $(ara2_vision_examples_SYSROOT)/usr/lib/pkgconfig:$(ara2_vision_examples_SYSROOT)/usr/lib/aarch64-linux-gnu/pkgconfig:$(ara2_vision_examples_SYSROOT)/usr/share/pkgconfig

ara2_vision_examples: $(ARA2_VISION_DEPS)
	@$(call download_repo,ara2_vision_examples,apps/gopoint)
	 $(call patch_apply,ara2_vision_examples,apps/gopoint)
	 $(call pkg_make_sysroot,ara2_vision_examples,$(ARA2_VISION_DEPS))
	 # The imx_nxp_ara2 SDK ships its client headers (dvapi.h etc.) under
	 # usr/include/sdk_ara, but this app's upstream CMakeLists.txt hardcodes the
	 # include dir as usr/include/ara2 (RTSDK_INCLUDE_DIR). Provide an ara2 ->
	 # sdk_ara compatibility symlink inside the private recipe-sysroot so the
	 # cmake existence check and the <dvapi.h> include both resolve. Only create
	 # it when the sdk_ara dir exists and ara2 is not already present.
	 if [ -d $(ara2_vision_examples_SYSROOT)/usr/include/sdk_ara ] && \
	    [ ! -e $(ara2_vision_examples_SYSROOT)/usr/include/ara2 ]; then \
	     ln -sfn sdk_ara $(ara2_vision_examples_SYSROOT)/usr/include/ara2 ; \
	 fi
	 $(call pkg_prepare_build,ara2_vision_examples)
	 $(call fbprint_b,"ara2_vision_examples")
	 export CC="$(CROSS_COMPILE)gcc --sysroot=$(ara2_vision_examples_SYSROOT)"
	 export CXX="$(CROSS_COMPILE)g++ --sysroot=$(ara2_vision_examples_SYSROOT)"
	 export PKG_CONFIG_SYSROOT_DIR="$(ara2_vision_examples_SYSROOT)"
	 export PKG_CONFIG_LIBDIR="$(ARA2_VISION_PKGCFG)"
	 export RTSDK_PATH="$(ara2_vision_examples_SYSROOT)"
	 QEMU_LD_PREFIX=$(ara2_vision_examples_SYSROOT) \
		cmake \
		-S $(ara2_vision_examples_S)/$(ARA2_VISION_APP_DIR) \
		-B $(ara2_vision_examples_B) \
		-D CMAKE_BUILD_TYPE=Release \
		-D CMAKE_INSTALL_PREFIX=/usr \
		-D CMAKE_SYSROOT="$(ara2_vision_examples_SYSROOT)" $(LOG_MUTE)
	 QEMU_LD_PREFIX=$(ara2_vision_examples_SYSROOT) \
		cmake --build $(ara2_vision_examples_B) $(LOG_MUTE)
	 DESTDIR=$(ara2_vision_examples_PKGROOT) cmake --install $(ara2_vision_examples_B) $(LOG_MUTE)
	 # Overlay the prebuilt usr/ tree shipped in the source (scripts, models,
	 # sample videos, launchers) as done by the Yocto do_install:append.
	 cp -rf $(ara2_vision_examples_S)/ara2-vision-examples/usr $(ara2_vision_examples_PKGROOT)/
	 $(call fbprint_d,"ara2_vision_examples")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/gopoint/ara2_vision_examples/debian. Requires 'make
# ara2_vision_examples' to have populated the recipe pkgroot first.
ara2_vision_examples_deb: ara2_vision_examples
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/gopoint/ara2_vision_examples
