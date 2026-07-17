# Copyright 2025-2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause

# A complex camera support library for Linux, Android, and ChromeOS
# imx95 imx8mm imx8ulp imx8mq

ifeq ($(CONFIG_SOC_IMX95),y)
  DEP_LIBCAM = mali_imx
else ifeq ($(CONFIG_SOC_IMX8),y)
  DEP_LIBCAM = gpu_viv
else
  DEP_LIBCAM =
endif

$(eval $(call pkg_dirs,libcamera,apps/multimedia))
libcamera_SYSROOT := $(PKG_WORK_DIR)/libcamera/recipe-sysroot

#libcamera:
libcamera: libdrm gstreamer gst_plugins_base $(DEP_LIBCAM)
	@$(call download_repo,libcamera,apps/multimedia)
	 $(call patch_apply,libcamera,apps/multimedia)
	 $(call pkg_make_sysroot,libcamera,libdrm gstreamer gst_plugins_base $(DEP_LIBCAM))
	 $(call pkg_prepare_build,libcamera)
	 $(call fbprint_b,"libcamera")
	 cd $(libcamera_S)
	 sed -e 's%@TARGET_CROSS@%$(CROSS_COMPILE)%g' -e 's%@STAGING_DIR@%$(libcamera_SYSROOT)%g' \
	     -e 's%@DESTDIR@%$(libcamera_PKGROOT)%g' $(FBDIR)/src/system/meson.cross > meson.cross
	 sed 's%@STAGING_DIR@%$(FBDIR)%g' $(FBDIR)/src/system/meson.native > meson.native
	 rm -rf build
	 export PATH=/usr/lib/qt6/libexec:$(PATH)
	 mkdir -p $(libcamera_SYSROOT)/usr/lib
	 # These runtime libs (with their .so/.so.N symlinks) come from the
	 # dependency pkgroots. Copy them from the specific dependency's pkgroot
	 # rather than from this recipe's own recipe-sysroot usr/lib (which the
	 # hardlink-farm merge leaves without the versioned .so symlinks).
	 cp -af $(gstreamer_PKGROOT)/usr/lib/libgstbase-1.0.so* $(libcamera_SYSROOT)/usr/lib/ 2>/dev/null || true
	 cp -af $(gstreamer_PKGROOT)/usr/lib/libgstreamer-1.0.so* $(libcamera_SYSROOT)/usr/lib/ 2>/dev/null || true
	 cp -af $(gst_plugins_base_PKGROOT)/usr/lib/libgstallocators-1.0.so* $(libcamera_SYSROOT)/usr/lib/ 2>/dev/null || true
	 if [ "$(CONFIG_SOC_IMX8)" = "y" ]; then
		cp -af $(gpu_viv_PKGROOT)/usr/lib/libEGL.so* $(libcamera_SYSROOT)/usr/lib/ 2>/dev/null || true
		cp -af $(gpu_viv_PKGROOT)/usr/lib/libGAL.so* $(libcamera_SYSROOT)/usr/lib/ 2>/dev/null || true
		cp -af $(gpu_viv_PKGROOT)/usr/lib/libgbm.so* $(libcamera_SYSROOT)/usr/lib/ 2>/dev/null || true
		cp -af $(gpu_viv_PKGROOT)/usr/lib/libgbm_viv.so* $(libcamera_SYSROOT)/usr/lib/ 2>/dev/null || true
		cp -af $(libdrm_PKGROOT)/usr/lib/libdrm.so* $(libcamera_SYSROOT)/usr/lib/ 2>/dev/null || true
	 fi
	 if [ -d "$(libcamera_SYSROOT)/usr/include/libpisp" ]; then
		mkdir -p "$(libcamera_SYSROOT)/usr/include/libpisp"
		cp -af "$(libcamera_SYSROOT)/usr/include/libpisp/." "$(libcamera_SYSROOT)/usr/include/libpisp/"
		install -m 644 $(libcamera_SYSROOT)/usr/lib/libpisp.so* "$(libcamera_SYSROOT)/usr/lib"
	 fi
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
		-Dgstreamer=enabled \
		-Dpycamera=enabled $(LOG_MUTE)
	 DESTDIR=$(libcamera_PKGROOT) ninja -C $(libcamera_B) install -v $(LOG_MUTE)
	 $(call fbprint_d,"libcamera")
