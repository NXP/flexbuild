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
	DEP_GST_PLUGIN = imx_gpu_g2d imx_vpu_hantro_vc imx_vpuwrap gpu_viv
else ifeq ($(CONFIG_SOC_IMX8QMMEK),y)
	_GST_PLUGIN_PLAT = MX8
	DEP_GST_PLUGIN = imx_dpu_g2d gpu_viv
else ifeq ($(CONFIG_SOC_IMX95),y)
	_GST_PLUGIN_PLAT = MX9
	DEP_GST_PLUGIN = imx_dpu_g2d
else ifeq ($(CONFIG_SOC_IMX91),y)
	_GST_PLUGIN_PLAT = MX9
	DEP_GST_PLUGIN = imx_pxp_g2d
endif



$(eval $(call pkg_dirs,imx_gst_plugin,apps/multimedia))


imx_gst_plugin_SYSROOT := $(PKG_WORK_DIR)/imx_gst_plugin/recipe-sysroot
imx_gst_plugin_KUAPIINC := $(PKG_WORK_DIR)/imx_gst_plugin/include-kuapi

#imx_gst_plugin:
imx_gst_plugin: $(DEP_GST_PLUGIN) imx_lib libdrm imx_parser gstreamer gst_plugins_base gst_plugins_bad imx_codec $(KHEADER_FILE)
	@$(call download_repo,imx_gst_plugin,apps/multimedia)
	 $(call patch_apply,imx_gst_plugin,apps/multimedia)
	 $(call pkg_make_sysroot,imx_gst_plugin,$(DEP_GST_PLUGIN) imx_lib libdrm imx_parser gstreamer gst_plugins_base gst_plugins_bad imx_codec)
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
	 if [ ! -f $(imx_gst_plugin_SYSROOT)/usr/include/imx-mm/audio-codec/fsl_unia.h ]; then
	     cp -af $(imx_gst_plugin_PKGROOT)/usr/include/imx-mm $(imx_gst_plugin_SYSROOT)/usr/include
	 fi
	 # libgstaudio/libgstpbutils are provided by the gst_plugins_base dependency
	 # and were already merged into the recipe-sysroot by pkg_make_sysroot above.
	 # Source from the dependency pkgroot (guarded) rather than this recipe's own
	 # pkgroot, which pkg_prepare_build empties.
	 mkdir -p $(imx_gst_plugin_SYSROOT)/usr/lib
	 cp -af $(gst_plugins_base_PKGROOT)/usr/lib/libgstaudio-1.0.so* $(imx_gst_plugin_SYSROOT)/usr/lib/ 2>/dev/null || true
	 cp -af $(gst_plugins_base_PKGROOT)/usr/lib/libgstpbutils-1.0.so* $(imx_gst_plugin_SYSROOT)/usr/lib/ 2>/dev/null || true
	 # The base sysroot also ships an older Debian libgstallocators under the
	 # multiarch dir (usr/lib/aarch64-linux-gnu) that LACKS the NXP phymem
	 # extensions (gst_buffer_is_phymem, gst_allocator_phymem_get_type, ...).
	 # The linker resolves the NEEDED soname from that stale multiarch copy
	 # first, so overwrite it with the NXP-patched gst_plugins_base library.
	 # Likewise, libgstvideo shipped in the base sysroot multiarch dir is the
	 # older Debian build that LACKS the NXP gst_phy_mem_meta extension. The
	 # NXP-patched copy is in gst_plugins_base pkgroot; overwrite the stale ones.
	 if [ -d $(imx_gst_plugin_SYSROOT)/usr/lib/aarch64-linux-gnu ]; then \
	     cp -af --remove-destination $(gst_plugins_base_PKGROOT)/usr/lib/libgstallocators-1.0.so* \
	         $(imx_gst_plugin_SYSROOT)/usr/lib/aarch64-linux-gnu/ 2>/dev/null || true; \
	     cp -af --remove-destination $(gst_plugins_base_PKGROOT)/usr/lib/libgstvideo-1.0.so* \
	         $(imx_gst_plugin_SYSROOT)/usr/lib/aarch64-linux-gnu/ 2>/dev/null || true; \
	 fi
	 $(call fbprint_b,"imx_gst_plugin")
	 meson setup $(imx_gst_plugin_B) \
	      -Dc_args="-I$(imx_gst_plugin_KUAPIINC) -O2 -pipe -g -feliminate-unused-debug-types -Wno-unused-variable -Wno-format -Wno-unused-value \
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
