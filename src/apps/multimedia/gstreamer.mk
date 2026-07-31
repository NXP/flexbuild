# Copyright 2021-2024,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause

# https://gstreamer.freedesktop.org

# GStreamer 1.0 framework for streaming media.
# GStreamer is a multimedia framework for encoding and decoding video and sound.
# It supports a wide range of formats including mp3, ogg, avi, mpeg and quicktime.

# introspection=enabled option depends on gobject-introspection for /usr/bin/g-ir-scanner g-ir-compiler on host
# depends on libgirepository1.0-dev for GLib-2.0.gir and GObject-2.0.gir on host
# depends on libgstreamer1.0-dev for /usr/share/gir-1.0/Gst-1.0.gir


$(eval $(call pkg_dirs,gstreamer,apps/multimedia))

gstreamer:
	@$(call download_repo,gstreamer,apps/multimedia)
	 $(call patch_apply,gstreamer,apps/multimedia)
	 $(call pkg_make_sysroot,gstreamer)
	 $(call pkg_prepare_build,gstreamer)
	 cd $(gstreamer_S)
	 $(call fbprint_b,"gstreamer")
	 export HAVE_PTP_HELPER_CAPABILITIES=0
	 if ! grep -q libexecdir= meson.build; then
	     sed -i "/pkgconfig_variables =/a\  'libexecdir=\$\{prefix\}/libexec'," meson.build
	     sed -i "/pkgconfig_variables =/a\  'datadir=\$\{prefix\}/share'," meson.build
	 fi
	 sed -e 's%@TARGET_CROSS@%$(CROSS_COMPILE)%g' -e 's%@STAGING_DIR@%$(gstreamer_SYSROOT)%g' \
	     -e 's%@DESTDIR@%$(gstreamer_PKGROOT)%g' $(FBDIR)/src/system/meson.cross > meson.cross
	 meson setup $(gstreamer_B) \
		--cross-file meson.cross \
		-Dc_args="--sysroot=$(gstreamer_SYSROOT) -I$(gstreamer_PKGROOT)/usr/local/include" \
		-Dc_link_args="-L$(gstreamer_PKGROOT)/usr/lib" \
		--prefix=/usr --buildtype=release --strip \
		-Dintrospection=disabled \
		-Ddoc=disabled \
		-Dexamples=disabled \
		-Ddbghelp=disabled \
		-Dnls=enabled \
		-Dbash-completion=disabled \
		-Dcheck=enabled \
		-Dcoretracers=disabled \
		-Dgst_debug=true \
		-Dlibdw=disabled \
		-Dtests=disabled \
		-Dtools=enabled \
		-Dtracer_hooks=true \
		-Dlibunwind=disabled $(LOG_MUTE)
	 DESTDIR=$(gstreamer_PKGROOT) ninja -C $(gstreamer_B) install $(LOG_MUTE)
	 $(call fbprint_d,"gstreamer")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/multimedia/gstreamer/debian. Requires 'make gstreamer' to have
# populated the recipe pkgroot first.
gstreamer_deb: gstreamer
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/multimedia/gstreamer
