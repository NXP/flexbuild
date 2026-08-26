# Copyright 2021-2024 NXP
#
# SPDX-License-Identifier: BSD-3-Clause


# Gstreamer iMX plugins

# depends on imx-codec imx-parser libdrm gstreamer1.0 gstreamer1.0-plugins-base gstreamer1.0-plugins-bad



ifeq ($(CONFIG_SOC_IMX93),y)
	_GST_PLUGIN_PLAT = MX9
	# i.MX93 has a PXP 2D engine. The plugin's meson build only compiles the
	# imxvideoconvert_pxp device (device-2d/imx_2d_device_pxp.c, -DUSE_PXP) when
	# it can find pxp_lib.h/libpxp in the sysroot. Those come from the imx_lib
	# recipe (built PLATFORM=IMX8ULP), which yocto also pulls in via
	# DEPENDS:append:mx93 = " imx-lib". Without it, meson reports
	# 'Has header "pxp_lib.h" : NO', builds 0 PXP features, and pipelines using
	# imxvideoconvert_pxp stall at PAUSED ("device g2d not exist"). g2d.h/libg2d
	# already come from the base sysroot, so G2D stays enabled too.
	DEP_GST_PLUGIN = imx_lib
	_GST_G2D_FLAG =

else ifeq ($(CONFIG_SOC_IMX8MP),y)
	_GST_PLUGIN_PLAT = MX8
	DEP_GST_PLUGIN = imx_gpu_g2d imx_vpu_hantro_vc imx_vpuwrap gpu_viv
	_GST_G2D_FLAG =
else ifeq ($(CONFIG_SOC_IMX8MM),y)
	_GST_PLUGIN_PLAT = MX8
	DEP_GST_PLUGIN = imx_gpu_g2d imx_vpuwrap gpu_viv
	_GST_G2D_FLAG =
else ifeq ($(CONFIG_SOC_IMX8QM),y)
	_GST_PLUGIN_PLAT = MX8
	DEP_GST_PLUGIN = imx_dpu_g2d gpu_viv
	_GST_G2D_FLAG =
else ifeq ($(CONFIG_SOC_IMX95),y)
	_GST_PLUGIN_PLAT = MX9
	DEP_GST_PLUGIN = imx_dpu_g2d
	_GST_G2D_FLAG =
else ifeq ($(CONFIG_SOC_IMX91),y)
	_GST_PLUGIN_PLAT = MX9
	# i.MX91 has no 2D acceleration engine: unlike i.MX93 (imxpxp), its machine
	# override only enables imxdrm, and imx-pxp-g2d is COMPATIBLE_MACHINE =
	# (mx93-nxp-bsp|mx943-nxp-bsp) in yocto, i.e. it is not built for mx91.
	# So do not pull in a G2D backend here, and compile out G2D support.
	DEP_GST_PLUGIN =
	_GST_G2D_FLAG = -DNO_G2D=1
endif




$(eval $(call pkg_dirs,imx_gst_plugin,apps/multimedia))


imx_gst_plugin_KUAPIINC := $(PKG_WORK_DIR)/imx_gst_plugin/include-kuapi

#imx_gst_plugin:
imx_gst_plugin: $(DEP_GST_PLUGIN) libdrm imx_parser gstreamer gst_plugins_base gst_plugins_bad imx_codec $(KHEADER_FILE)
	@$(call download_repo,imx_gst_plugin,apps/multimedia)
	 $(call patch_apply,imx_gst_plugin,apps/multimedia)
	 $(call pkg_make_sysroot,imx_gst_plugin,$(DEP_GST_PLUGIN) libdrm imx_parser gstreamer gst_plugins_base gst_plugins_bad imx_codec)
	 $(call pkg_prepare_build,imx_gst_plugin)
	 # gstimxcommon.c uses NXP dma-buf extensions (DMA_BUF_IOCTL_PHYS, struct
	 # dma_buf_phys) that exist only in the NXP kernel uapi linux/dma-buf.h.
	 # Overwrite the base Debian copy in this private recipe-sysroot with the NXP
	 # kernel uapi linux headers so the meson-injected sysroot include dir wins.
	 cp -af --remove-destination $(PKG_PKGROOT_DIR)/kheader/usr/include/linux/. \
	     $(imx_gst_plugin_SYSROOT)/usr/include/linux/ 2>/dev/null || true
	 # The toolchain built-in linux headers are searched before the sysroot
	 # usr/include, so also stage the NXP kernel uapi headers into a non-standard
	 # include dir and add a plain -I (searched before the built-in dirs).
	 rm -rf $(imx_gst_plugin_KUAPIINC)
	 mkdir -p $(imx_gst_plugin_KUAPIINC)/linux $(imx_gst_plugin_KUAPIINC)/sound
	 cp -af --remove-destination $(PKG_PKGROOT_DIR)/kheader/usr/include/linux/. \
	     $(imx_gst_plugin_KUAPIINC)/linux/ 2>/dev/null || true
	 # imxasrc-lib-hw.h uses NXP compress-offload extensions (struct snd_compr_task,
	 # snd_compr_task_status) that exist only in the NXP kernel uapi sound headers.
	 cp -af --remove-destination $(PKG_PKGROOT_DIR)/kheader/usr/include/sound/. \
	     $(imx_gst_plugin_KUAPIINC)/sound/ 2>/dev/null || true
	 cd $(imx_gst_plugin_S)
	 export CC="$(CROSS_COMPILE)gcc --sysroot=$(imx_gst_plugin_SYSROOT)"
	 export CROSS=$(CROSS_COMPILE)
	 export PKG_CONFIG_SYSROOT_DIR=""
	 sed -e 's%@TARGET_CROSS@%$(CROSS_COMPILE)%g' -e 's%@STAGING_DIR@%$(imx_gst_plugin_SYSROOT)%g' \
	     -e 's%@DESTDIR@%$(imx_gst_plugin_PKGROOT)%g' $(FBDIR)/src/system/meson.cross > meson.cross
	 sed -i "s/libfslaudiocodec', required: false/libfslaudiocodec', required: true/"  plugins/meson.build
	 $(call fbprint_b,"imx_gst_plugin")
	 meson setup $(imx_gst_plugin_B) \
	      -Dc_args="-I$(imx_gst_plugin_KUAPIINC) -O2 -pipe -g -feliminate-unused-debug-types -Wno-unused-variable -Wno-format -Wno-unused-value \
			-Wno-unused-function -Wno-error=nonnull -Wno-error=implicit-function-declaration $(_GST_G2D_FLAG) \
			-I$(imx_gst_plugin_PKGROOT)/usr/include -I$(imx_gst_plugin_PKGROOT)/usr/include/gstreamer-1.0" \
	      -Dc_link_args="-L$(imx_gst_plugin_PKGROOT)/usr/lib/gstreamer-1.0 -L$(imx_gst_plugin_PKGROOT)/usr/lib \
			-L$(imx_gst_plugin_SYSROOT)/usr/lib -Wl,-rpath-link=$(imx_gst_plugin_SYSROOT)/usr/lib -lgsttag-1.0 -lasound " \
	      --prefix=/usr --buildtype=release \
	      --cross-file meson.cross \
	      -Dplatform=$(_GST_PLUGIN_PLAT) $(LOG_MUTE)
	 DESTDIR=$(imx_gst_plugin_PKGROOT) ninja -C $(imx_gst_plugin_B) install $(LOG_MUTE)
	 sed -i 's|$(imx_gst_plugin_SYSROOT)||g' $(imx_gst_plugin_PKGROOT)/usr/share/beep_registry_1.0.arm.cf
	 sed -i 's|$(imx_gst_plugin_SYSROOT)||g' $(imx_gst_plugin_PKGROOT)/usr/share/aiur_registry_1.0.arm.cf
	 $(call fbprint_d,"imx_gst_plugin")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/multimedia/imx_gst_plugin/debian. Requires 'make imx_gst_plugin' to have
# populated the recipe pkgroot first.
imx_gst_plugin_deb: imx_gst_plugin
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/multimedia/imx_gst_plugin
