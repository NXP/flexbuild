# Copyright 2021-2023,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause


# https://gstreamer.freedesktop.org


$(eval $(call pkg_dirs,gst_plugins_ugly,apps/multimedia))
gst_plugins_ugly_SYSROOT := $(PKG_WORK_DIR)/gst_plugins_ugly/recipe-sysroot

gst_plugins_ugly: gst_plugins_base
	@$(call download_repo,gst_plugins_ugly,apps/multimedia)
	 $(call patch_apply,gst_plugins_ugly,apps/multimedia)
	 $(call pkg_make_sysroot,gst_plugins_ugly,gst_plugins_base)
	 $(call pkg_prepare_build,gst_plugins_ugly)
	 cd $(gst_plugins_ugly_S)
	 export CROSS=$(CROSS_COMPILE)
	 sed -e 's%@TARGET_CROSS@%$(CROSS_COMPILE)%g' -e 's%@STAGING_DIR@%$(gst_plugins_ugly_SYSROOT)%g' \
	     -e 's%@DESTDIR@%$(gst_plugins_ugly_PKGROOT)%g' $(FBDIR)/src/system/meson.cross > meson.cross
	 $(call fbprint_b,"gst_plugins_ugly")
	 meson setup $(gst_plugins_ugly_B) \
		-Dc_args="-I$(gst_plugins_ugly_SYSROOT)/usr/include/gstreamer-1.0 -I$(gst_plugins_ugly_PKGROOT)/usr/include" \
		-Dc_link_args="-L$(gst_plugins_ugly_PKGROOT)/usr/lib -L$(gst_plugins_ugly_SYSROOT)/usr/lib/aarch64-linux-gnu -ludev \
			-lpthread -lgstvideo-1.0 -lgstsdp-1.0" \
		--prefix=/usr --buildtype=release \
		--cross-file meson.cross \
		--strip \
		-Dx264=enabled \
		-Dmpeg2dec=enabled \
		-Dsidplay=disabled \
		-Dorc=enabled $(LOG_MUTE)
	 DESTDIR=$(gst_plugins_ugly_PKGROOT) ninja -C $(gst_plugins_ugly_B) install $(LOG_MUTE)
	 $(call fbprint_d,"gst_plugins_ugly")
