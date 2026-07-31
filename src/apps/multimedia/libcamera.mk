# Copyright 2025-2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause

# A complex camera support library for Linux, Android, and ChromeOS
# imx95 imx8mm imx8ulp imx8mq

ifeq ($(CONFIG_SOC_IMX95),y)
  # Only imx95 pulls in the GStreamer stack; imx8 does not need it.
  DEP_LIBCAM = mali_imx gstreamer gst_plugins_base
  # Only imx95 ships the GStreamer/pycamera integration.
  LIBCAM_GSTREAMER = enabled
  LIBCAM_PYCAMERA = enabled
else ifeq ($(CONFIG_SOC_IMX8),y)
  DEP_LIBCAM = gpu_viv
  # imx8 does not build the GStreamer element or the pycamera bindings.
  LIBCAM_GSTREAMER = disabled
  LIBCAM_PYCAMERA = disabled
else
  DEP_LIBCAM =
  LIBCAM_GSTREAMER = disabled
  LIBCAM_PYCAMERA = disabled
endif


$(eval $(call pkg_dirs,libcamera,apps/multimedia))

#libcamera:
libcamera: libdrm $(DEP_LIBCAM)
	@$(call download_repo,libcamera,apps/multimedia)
	 $(call patch_apply,libcamera,apps/multimedia)
	 $(call pkg_make_sysroot,libcamera,libdrm $(DEP_LIBCAM))
	 $(call pkg_prepare_build,libcamera)
	 $(call fbprint_b,"libcamera")
	 cd $(libcamera_S)
	 sed -e 's%@TARGET_CROSS@%$(CROSS_COMPILE)%g' -e 's%@STAGING_DIR@%$(libcamera_SYSROOT)%g' \
	     -e 's%@DESTDIR@%$(libcamera_PKGROOT)%g' $(FBDIR)/src/system/meson.cross > meson.cross
	 sed 's%@STAGING_DIR@%$(FBDIR)%g' $(FBDIR)/src/system/meson.native > meson.native
	 export PATH=/usr/lib/qt6/libexec:$(PATH)
	 PKG_CONFIG_SYSROOT_DIR="" \
	 LD_LIBRARY_PATH="" \
	 PKG_CONFIG_Qt6Core_libexecdir=/usr/lib/qt6/libexec \
	 PKG_CONFIG_Qt6Core_host_bins=/usr/lib/qt6/libexec \
	 meson setup $(libcamera_B) \
		--prefix=/usr --buildtype=release \
		--cross-file=meson.cross \
		--native-file=meson.native \
		-Dpipelines=imx8-isi,mali-c55,simple,uvcvideo,nxp/neo \
		-Dv4l2=enabled \
		-Dcam=enabled \
		-Dlc-compliance=disabled \
		-Dtest=false \
		-Ddocumentation=disabled \
		-Dgstreamer=$(LIBCAM_GSTREAMER) \
		-Dpycamera=$(LIBCAM_PYCAMERA) $(LOG_MUTE)
	 DESTDIR=$(libcamera_PKGROOT) ninja -C $(libcamera_B) install -v $(LOG_MUTE)
	 find $(libcamera_PKGROOT) -type d -name '__pycache__' -prune -exec rm -rf {} +
	 $(call fbprint_d,"libcamera")


# Package the built runtime into a Debian .deb using the control dir under
# src/apps/multimedia/libcamera/debian. Requires 'make libcamera' to have
# populated the recipe pkgroot first.
libcamera_deb: libcamera
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/multimedia/libcamera
