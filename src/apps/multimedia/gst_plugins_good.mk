# Copyright 2021-2024,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause




$(eval $(call pkg_dirs,gst_plugins_good,apps/multimedia))
gst_plugins_good_SYSROOT := $(PKG_WORK_DIR)/gst_plugins_good/recipe-sysroot

gst_plugins_good: gstreamer gst_plugins_base libdrm
	@$(call download_repo,gst_plugins_good,apps/multimedia)
	 $(call patch_apply,gst_plugins_good,apps/multimedia)
	 $(call pkg_make_sysroot,gst_plugins_good,gstreamer gst_plugins_base libdrm)
	 $(call pkg_prepare_build,gst_plugins_good)
	 cd $(gst_plugins_good_S)
	 sed -e 's%@TARGET_CROSS@%$(CROSS_COMPILE)%g' -e 's%@STAGING_DIR@%$(gst_plugins_good_SYSROOT)%g' \
	     -e 's%@DESTDIR@%$(gst_plugins_good_PKGROOT)%g' $(FBDIR)/src/system/meson.cross > meson.cross
	 mkdir -p $(gst_plugins_good_SYSROOT)/usr/include/gstreamer-1.0 $(gst_plugins_good_SYSROOT)/usr/lib/
	 # gstreamer-1.0 headers and libgsttag are provided by the gst_plugins_base
	 # dependency and were already merged into the recipe-sysroot by pkg_make_sysroot
	 # above. Source from the dependency pkgroot (guarded) rather than this recipe's
	 # own pkgroot, which pkg_prepare_build empties.
	 rsync -a $(gst_plugins_base_PKGROOT)/usr/include/gstreamer-1.0/ $(gst_plugins_good_SYSROOT)/usr/include/gstreamer-1.0/ 2>/dev/null || true
	 rsync -a --inplace $(gst_plugins_base_PKGROOT)/usr/lib/libgsttag-1.0.so* $(gst_plugins_good_SYSROOT)/usr/lib/ 2>/dev/null || true
	 $(call fbprint_b,"gst_plugins_good")
	 meson setup $(gst_plugins_good_B) \
		-Dc_args="-I$(gst_plugins_good_SYSROOT)/usr/include/gstreamer-1.0 \
			  -I$(gst_plugins_good_SYSROOT)/usr/lib/gstreamer-1.0/include -I$(gst_plugins_good_SYSROOT)/usr/include" \
		-Dc_link_args="-L$(gst_plugins_good_SYSROOT)/usr/lib \
			-L$(gst_plugins_good_SYSROOT)/usr/lib/aarch64-linux-gnu -lgstnet-1.0 -lgstrtp-1.0 -lgstrtsp-1.0 \
			-lgstaudio-1.0 -lgstvideo-1.0 -lgstallocators-1.0 -lgstpbutils-1.0 -lEGL -lgbm" \
		-Dcpp_link_args="-L$(gst_plugins_good_SYSROOT)/usr/lib -L$(gst_plugins_good_SYSROOT)/usr/lib/aarch64-linux-gnu -lgstnet-1.0 \
			-lgstrtp-1.0 -lgstrtsp-1.0 -lgstaudio-1.0 -lgstvideo-1.0 -lgstallocators-1.0 \
			-lgstpbutils-1.0 -lEGL -lgbm" \
		--prefix=/usr --buildtype=release \
		--cross-file meson.cross \
		--strip \
		-Dasm=disabled \
		-Dbz2=enabled \
		-Dcairo=enabled \
		-Ddv1394=disabled \
		-Dflac=enabled \
		-Dgdk-pixbuf=enabled \
		-Dgtk3=enabled \
		-Dv4l2-gudev=enabled \
		-Djack=disabled \
		-Djpeg=enabled \
		-Dlame=enabled \
		-Dpng=enabled \
		-Dv4l2-libv4l2=disabled \
		-Dmpg123=enabled \
		-Dorc=enabled \
		-Dpulse=enabled \
		-Dqt5=disabled \
		-Drpicamsrc=disabled \
		-Dsoup=enabled \
		-Dspeex=enabled \
		-Dtaglib=enabled \
		-Dv4l2=enabled \
		-Dv4l2-probe=true \
		-Dvpx=disabled \
		-Dwavpack=disabled \
		-Dximagesrc=enabled \
		-Dximagesrc-xshm=enabled \
		-Dximagesrc-xfixes=enabled \
		-Dximagesrc-xdamage=enabled \
		\
		-Dexamples=disabled \
		-Dnls=enabled \
		-Ddoc=disabled \
		-Daalib=disabled \
		-Ddirectsound=disabled \
		-Ddv=disabled \
		-Dlibcaca=disabled \
		-Doss=enabled \
		-Doss4=disabled \
		-Dosxaudio=disabled \
		-Dosxvideo=disabled \
		-Dshout2=disabled \
		-Dtwolame=disabled \
		-Dwaveform=disabled $(LOG_MUTE)
	 DESTDIR=$(gst_plugins_good_PKGROOT) ninja -C $(gst_plugins_good_B) install $(LOG_MUTE)
	 $(call fbprint_d,"gst_plugins_good")
