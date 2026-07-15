# Copyright 2021-2024 NXP
#
# SPDX-License-Identifier: BSD-3-Clause


# 'base' GStreamer plugins and helper libraries
# https://gstreamer.freedesktop.org

# need to set gl_winsys with x11 to include libX11-xcb.so libX11.so for libgstgl-1.0.so

# depends on: linux-headers


ifeq ($(CONFIG_SOC_IMX95),y)
  DEP_GSTBASE := mali_imx imx_dpu_g2d
else ifeq ($(CONFIG_SOC_IMX8M),y)
  DEP_GSTBASE := gpu_viv imx_gpu_g2d
else ifeq ($(CONFIG_SOC_IMX8QMMEK),y)
  DEP_GSTBASE := imx_dpu_g2d
else
  DEP_GSTBASE :=
endif


$(eval $(call pkg_dirs,gst_plugins_base,apps/multimedia))
gst_plugins_base_SYSROOT := $(PKG_WORK_DIR)/gst_plugins_base/recipe-sysroot

#gst_plugins_base:
gst_plugins_base: $(DEP_GSTBASE) libdrm gstreamer alsa_lib wayland_protocols $(KHEADER_FILE)
	@$(call download_repo,gst_plugins_base,apps/multimedia)
	 $(call pkg_make_sysroot,gst_plugins_base,$(DEP_GSTBASE) libdrm gstreamer alsa_lib wayland_protocols)
	 $(call pkg_prepare_build,gst_plugins_base)
	 cd $(gst_plugins_base_S)
	 mkdir -p $(gst_plugins_base_PKGROOT)/usr/lib/pkgconfig
	 if ! grep -q libexecdir= meson.build; then
	     sed -i "/pkgconfig_variables =/a\  'libexecdir=\$\{prefix\}/libexec'," meson.build
	     sed -i "/pkgconfig_variables =/a\  'datadir=\$\{prefix\}/share'," meson.build
	 fi
	 sed -e 's%@TARGET_CROSS@%$(CROSS_COMPILE)%g' -e 's%@STAGING_DIR@%$(gst_plugins_base_SYSROOT)%g' \
	     -e 's%@DESTDIR@%$(gst_plugins_base_PKGROOT)%g' $(FBDIR)/src/system/meson.cross > meson.cross
	 mkdir -p $(gst_plugins_base_SYSROOT)/usr/include $(gst_plugins_base_SYSROOT)/usr/share/ $(gst_plugins_base_SYSROOT)/usr/lib/
	 if [ ! -f $(gst_plugins_base_SYSROOT)/usr/include/gstreamer-1.0/gst/gstbytearrayinterface.h ]; then
	     cp -af $(gst_plugins_base_PKGROOT)/usr/include/gstreamer-1.0 $(gst_plugins_base_SYSROOT)/usr/include
	 fi
	 $(call fbprint_b,"gst_plugins_base")
	 cp -af $(gst_plugins_base_PKGROOT)/usr/share/{pkgconfig,wayland-protocols} $(gst_plugins_base_SYSROOT)/usr/share/
	 rm -f $(gst_plugins_base_SYSROOT)/usr/lib/aarch64-linux-gnu/{libgstbase-1.0.so.0,libgstaudio-1.0.so.0,libgstvideo-1.0.so.0,libgsttag-1.0.so.0,libgstpbutils-1.0.so.0}
	 rm -f $(gst_plugins_base_SYSROOT)/usr/lib/aarch64-linux-gnu/{libgstallocators-1.0.so.0,libgstreamer-1.0.so.0,libdrm.so.2}
	 export CC="$(CROSS_COMPILE)gcc --sysroot=$(gst_plugins_base_SYSROOT)"
	 export CXX="$(CROSS_COMPILE)g++ --sysroot=$(gst_plugins_base_SYSROOT)"
	 export GI_SCANNER_DISABLE_CACHE=1
	 meson setup $(gst_plugins_base_B) \
		--cross-file meson.cross \
		-Dc_args="-I$(gst_plugins_base_PKGROOT)/usr/include -I$(gst_plugins_base_PKGROOT)/usr/include/gstreamer-1.0" \
		-Dc_link_args="-L$(gst_plugins_base_PKGROOT)/usr/lib -L$(gst_plugins_base_PKGROOT)/usr/lib/gstreamer-1.0 \
			       -L$(gst_plugins_base_SYSROOT)/usr/lib/aarch64-linux-gnu -Wl,-rpath-link=$(gst_plugins_base_PKGROOT)/usr/lib \
			       -lEGL -lgstbase-1.0 -lgstreamer-1.0 -lpthread -ldl" \
		-Dcpp_link_args="-L$(gst_plugins_base_PKGROOT)/usr/lib -L$(gst_plugins_base_PKGROOT)/usr/lib/gstreamer-1.0 -L$(gst_plugins_base_SYSROOT)/usr/lib/aarch64-linux-gnu \
			       -lEGL -lgstbase-1.0 -lgstreamer-1.0 -lpthread -ldl -Wl,-rpath-link=$(gst_plugins_base_PKGROOT)/usr/lib" \
		--prefix=/usr --buildtype=release \
		--strip \
		-Dintrospection=disabled \
		-Dexamples=disabled \
		-Dnls=enabled \
		-Ddoc=disabled \
		-Dgl_api=gles2 \
		-Dgl_platform=egl \
		-Dgl_winsys=egl,viv-fb,wayland,x11 \
		-Dalsa=enabled \
		-Dcdparanoia=disabled \
		-Dgl-graphene=disabled \
		-Dgl-jpeg=disabled \
		-Dogg=enabled \
		-Dopus=disabled \
		-Dorc=enabled \
		-Dpango=enabled \
		-Dgl-png=enabled \
		-Dqt5=disabled \
		-Dtheora=enabled \
		-Dtremor=disabled \
		-Dlibvisual=disabled \
		-Dvorbis=enabled \
		-Dx11=enabled \
		-Dxvideo=enabled \
		-Dxshm=enabled $(LOG_MUTE)
	 DESTDIR=$(gst_plugins_base_PKGROOT) ninja -C $(gst_plugins_base_B) install $(LOG_MUTE)
	 cp -af $(gst_plugins_base_PKGROOT)/usr/lib/libgstvideo-1.0.so* $(gst_plugins_base_SYSROOT)/usr/lib/
	 cp -af $(gst_plugins_base_PKGROOT)/usr/lib/libgstpbutils-1.0.so* $(gst_plugins_base_SYSROOT)/usr/lib/
	 cp -af $(gst_plugins_base_PKGROOT)/usr/lib/libgstaudio-1.0.so* $(gst_plugins_base_SYSROOT)/usr/lib/
	 $(call fbprint_d,"gst_plugins_base")
