# Copyright 2021-2024,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause


# https://wiki.gnome.org/Apps/Cheese
# Take photos and videos with your webcam, with fun graphical effects


# depends on gstreamer1.0 gstreamer1.0-plugins-base libcanberra gtk4 clutter-1.0 clutter-gst-3.0
#	  libclutter-gtk-1.0-dev vala-native gnome-desktop libxml2-native gdk-pixbuf-native itstool-native


$(eval $(call pkg_dirs,cheese,apps/multimedia))
cheese_SYSROOT := $(PKG_WORK_DIR)/cheese/recipe-sysroot

#cheese:
cheese: clutter_gst gst_plugins_bad
	@$(call download_repo,cheese,apps/multimedia,submod)
	 $(call patch_apply,cheese,apps/multimedia)
	 $(call pkg_make_sysroot,cheese,clutter_gst gst_plugins_bad)
	 $(call pkg_prepare_build,cheese)
	 cd $(cheese_S)
	 sed -e 's%@TARGET_CROSS@%$(CROSS_COMPILE)%g' -e 's%@STAGING_DIR@%$(cheese_SYSROOT)%g' \
	     -e 's%@DESTDIR@%$(cheese_PKGROOT)%g' $(FBDIR)/src/system/meson.cross > meson.cross
	 $(call fbprint_b,"cheese")
	 rm -f $(cheese_SYSROOT)/usr/lib/aarch64-linux-gnu/libgstallocators-1.0.so.0
	 mkdir -p $(cheese_SYSROOT)/usr/include
	 cp -af $(cheese_PKGROOT)/usr/include/cogl $(cheese_SYSROOT)/usr/include
	 meson setup $(cheese_B) \
		-Dc_args="-I$(cheese_PKGROOT)/usr/include/gstreamer-1.0 -I$(cheese_PKGROOT)/usr/include \
			  -I$(cheese_PKGROOT)/usr/include/clutter-gst-3.0" \
		-Dc_link_args="-L$(cheese_PKGROOT)/usr/lib -L$(cheese_SYSROOT)/usr/lib/aarch64-linux-gnu -lgstbase-1.0 -lclutter-gst-3.0" \
		-Dcpp_link_args="-L$(cheese_PKGROOT)/usr/lib -L$(cheese_SYSROOT)/usr/lib/aarch64-linux-gnu -lgstbase-1.0 -lclutter-gst-3.0" \
		--prefix=/usr --buildtype=release \
		--cross-file meson.cross \
		--strip \
		-Dintrospection=false \
		-Dgtk_doc=false \
		-Dman=false $(LOG_MUTE)
	 DESTDIR=$(cheese_PKGROOT) ninja -v -C $(cheese_B) install $(LOG_MUTE)
	 rm -f $(cheese_PKGROOT)/usr/share/icons/hicolor/scalable/apps/org.gnome.Cheese.svg
	 rm -f $(cheese_PKGROOT)/usr/share/icons/hicolor/symbolic/apps/org.gnome.Cheese-symbolic.svg
	 $(call fbprint_d,"cheese")
