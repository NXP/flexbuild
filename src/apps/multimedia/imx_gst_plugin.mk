# Copyright 2021-2024 NXP
#
# SPDX-License-Identifier: BSD-3-Clause


# Gstreamer iMX plugins

# depends on imx-codec imx-parser libdrm gstreamer1.0 gstreamer1.0-plugins-base gstreamer1.0-plugins-bad



ifeq ($(CONFIG_SOC_IMX93),y)
	_GST_PLUGIN_PLAT = MX9
	DEP_GST_PLUGIN = imx_pxp_g2d
else ifeq ($(CONFIG_SOC_IMX8M),y)
	_GST_PLUGIN_PLAT = MX8
	DEP_GST_PLUGIN = imx_gpu_g2d imx_vpu_hantro_vc imx_vpuwrap
else ifeq ($(CONFIG_SOC_IMX8QMMEK),y)
	_GST_PLUGIN_PLAT = MX8
	DEP_GST_PLUGIN = imx_dpu_g2d
else ifeq ($(CONFIG_SOC_IMX95),y)
	_GST_PLUGIN_PLAT = MX9
	DEP_GST_PLUGIN = imx_dpu_g2d
else ifeq ($(CONFIG_SOC_IMX91),y)
	_GST_PLUGIN_PLAT = MX9
	DEP_GST_PLUGIN = imx_pxp_g2d
endif


$(eval $(call pkg_dirs,imx_gst_plugin,apps/multimedia))
imx_gst_plugin_SYSROOT := $(PKG_WORK_DIR)/imx_gst_plugin/recipe-sysroot

#imx_gst_plugin:
imx_gst_plugin: $(DEP_GST_PLUGIN) imx_lib libdrm imx_parser gst_plugins_bad imx_codec
	@$(call download_repo,imx_gst_plugin,apps/multimedia)
	 $(call patch_apply,imx_gst_plugin,apps/multimedia)
	 $(call pkg_make_sysroot,imx_gst_plugin,$(DEP_GST_PLUGIN) imx_lib libdrm imx_parser gst_plugins_bad imx_codec)
	 $(call pkg_prepare_build,imx_gst_plugin)
	 cd $(imx_gst_plugin_S)
	 export CC="$(CROSS_COMPILE)gcc --sysroot=$(imx_gst_plugin_SYSROOT)"
	 export CROSS=$(CROSS_COMPILE)
	 export PKG_CONFIG_SYSROOT_DIR=""
	 sed -e 's%@TARGET_CROSS@%$(CROSS_COMPILE)%g' -e 's%@STAGING_DIR@%$(imx_gst_plugin_SYSROOT)%g' \
	     -e 's%@DESTDIR@%$(imx_gst_plugin_PKGROOT)%g' $(FBDIR)/src/system/meson.cross > meson.cross
	 sed -i "s/libfslaudiocodec', required: false/libfslaudiocodec', required: true/"  plugins/meson.build
	 if [ ! -f $(imx_gst_plugin_SYSROOT)/usr/include/imx-mm/audio-codec/fsl_unia.h ]; then
	     cp -af $(imx_gst_plugin_PKGROOT)/usr/include/imx-mm $(imx_gst_plugin_SYSROOT)/usr/include
	 fi
	 mkdir -p $(imx_gst_plugin_SYSROOT)/usr/lib
	 cp -af $(imx_gst_plugin_PKGROOT)/usr/lib/libgstaudio-1.0.so* $(imx_gst_plugin_SYSROOT)/usr/lib/
	 cp -af $(imx_gst_plugin_PKGROOT)/usr/lib/libgstpbutils-1.0.so* $(imx_gst_plugin_SYSROOT)/usr/lib/
	 $(call fbprint_b,"imx_gst_plugin")
	 meson setup $(imx_gst_plugin_B) \
	      -Dc_args="-O2 -pipe -g -feliminate-unused-debug-types -Wno-unused-variable -Wno-format -Wno-unused-value \
			-Wno-unused-function -Wno-error=nonnull -Wno-error=implicit-function-declaration -DNO_G2D=1 \
			-I$(imx_gst_plugin_PKGROOT)/usr/include -I$(imx_gst_plugin_PKGROOT)/usr/include/gstreamer-1.0" \
	      -Dc_link_args="-L$(imx_gst_plugin_PKGROOT)/usr/lib/gstreamer-1.0 -L$(imx_gst_plugin_PKGROOT)/usr/lib -lgsttag-1.0 -lasound " \
	      --prefix=/usr --buildtype=release \
	      --cross-file meson.cross \
	      -Dplatform=$(_GST_PLUGIN_PLAT) $(LOG_MUTE)
	 DESTDIR=$(imx_gst_plugin_PKGROOT) ninja -C $(imx_gst_plugin_B) install $(LOG_MUTE)
	 sed -i 's|$(imx_gst_plugin_SYSROOT)||g' $(imx_gst_plugin_PKGROOT)/usr/share/beep_registry_1.0.arm.cf
	 sed -i 's|$(imx_gst_plugin_SYSROOT)||g' $(imx_gst_plugin_PKGROOT)/usr/share/aiur_registry_1.0.arm.cf
	 $(call fbprint_d,"imx_gst_plugin")
