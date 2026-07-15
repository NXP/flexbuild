# Copyright 2023-2024,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause


# GStreamer integration library for Clutter
# clutter-gst is an integration library for using GStreamer with Clutter.
# It provides a GStreamer sink to upload frames to GL and an actor that implements the ClutterGstPlayer interface using playbin.
# http://www.clutter-project.org

# depends on clutter-1.0 which depends on cogl-1.0
# depends on gstreamer1.0-plugins-base gstreamer1.0-plugins-bad clutter-1.0 libgudev
#
# Yocto-like out-of-tree build. DEPENDS: gst_plugins_bad, cogl, libdrm. Builds
# against a PRIVATE recipe-sysroot = base sysroot + dependency pkgroots and
# installs only into its own pkgroot (Yocto ${D}). The base sysroot is never
# modified. See include/pkgbuild.mk.

$(eval $(call pkg_dirs,clutter_gst))
# Dependent recipe: use a private recipe-sysroot assembled from base + deps.
clutter_gst_SYSROOT := $(PKG_WORK_DIR)/clutter_gst/recipe-sysroot

clutter_gst: gst_plugins_bad cogl libdrm
	@$(call download_repo,clutter_gst,apps/graphics,submod)
	$(call patch_apply,clutter_gst,apps/graphics)
	$(call fbprint_b,"clutter_gst")
	$(call pkg_make_sysroot,clutter_gst,gst_plugins_bad cogl libdrm)
	cd $(clutter_gst_S)
	sed -i 's/noinst_PROGRAMS/bin_PROGRAMS/' examples/Makefile.am
	sed -i 's/autoreconf -v --install/autoreconf --install/g' autogen.sh
	export CFLAGS="-I$(clutter_gst_SYSROOT)/usr/include -I$(clutter_gst_SYSROOT)/usr/include/gstreamer-1.0 \
			-I$(clutter_gst_SYSROOT)/usr/include/clutter-1.0"
	export GST_PLUGIN_SCANNER_1_0=$(clutter_gst_S)/gst-plugin-scanner-dummy
	[ -f Makefile ] && $(MAKE) distclean &>/dev/null || true
	./autogen.sh --prefix=/usr --host=aarch64-linux-gnu $(LOG_MUTE)
	./configure CC="$(CROSS_COMPILE)gcc --sysroot=$(clutter_gst_SYSROOT)" \
	 	--host=aarch64-linux-gnu \
		--enable-introspection=no \
		--disable-gtk-doc \
		--disable-static \
		--enable-nls \
		--prefix=/usr $(LOG_MUTE)
	$(MAKE) $(LOG_MUTE)
	DESTDIR=$(clutter_gst_PKGROOT) $(MAKE) install $(LOG_MUTE)
	$(call fbprint_d,"clutter_gst")
