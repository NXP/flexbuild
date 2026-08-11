# Copyright 2024,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause

# A GStreamer NNstreamer pipelines real-time profiling plugin
# gst-shark will be used for non-imx8mp platforms to profile NN pipelines.
# including imx91, imx93, imx95 and imx8.

# Depend: gstreamer1.0 gstreamer1.0-plugins-base gstreamer1.0-plugins-bad libgpuperfcnt perf
#
# Yocto-like build. DEPENDS: gst_plugins_bad, libgpuperfcnt. Builds against a
# PRIVATE recipe-sysroot = base sysroot + dependency pkgroots and installs only
# into its own pkgroot (Yocto ${D}). The base sysroot is never modified.
# See include/pkgbuild.mk.

$(eval $(call pkg_dirs,nnshark,apps/ml))

nnshark: gstreamer gst_plugins_base gst_plugins_bad libgpuperfcnt
	@$(call download_repo,nnshark,apps/ml,submod)
	 $(call patch_apply,nnshark,apps/ml)
	 $(call fbprint_b,"nnshark")
	 $(call pkg_make_sysroot,nnshark,gstreamer gst_plugins_base gst_plugins_bad libgpuperfcnt)
	 $(call pkg_prepare_build,nnshark)
	 export CPPFLAGS="-I$(nnshark_SYSROOT)/usr/include -I$(nnshark_SYSROOT)/usr/local/include"
	 export LDFLAGS="-L$(nnshark_SYSROOT)/usr/lib -L$(nnshark_SYSROOT)/usr/local/lib -Wl,-rpath-link,$(nnshark_SYSROOT)/usr/lib"
	 # Point pkg-config at the private recipe-sysroot so gstreamer-1.0 (and the
	 # gstconfig.h that carries GST_DISABLE_GST_DEBUG) is resolved from the
	 # merged dependency pkgroots rather than the base sysroot, which has no
	 # gstreamer. Clear PKG_CONFIG_PATH so the base sysroot .pc files set by
	 # setup.env do not shadow the recipe-sysroot copies.
	 export PKG_CONFIG_LIBDIR=$(nnshark_SYSROOT)/usr/lib/pkgconfig:$(nnshark_SYSROOT)/usr/lib/aarch64-linux-gnu/pkgconfig:$(nnshark_SYSROOT)/usr/share/pkgconfig
	 export PKG_CONFIG_SYSROOT_DIR=$(nnshark_SYSROOT)
	 export PKG_CONFIG_PATH=
	 cd $(nnshark_S)
	 sed -i 's/--exclude=gtkdocize//' autogen.sh
	 ./autogen.sh --noconfigure --prefix=/usr --host=aarch64-linux-gnu $(LOG_MUTE)
	 ./configure CC="$(CROSS_COMPILE)gcc --sysroot=$(nnshark_SYSROOT)" \
	 	--host=aarch64-linux-gnu \
		--disable-graphviz \
		--disable-gtk-doc \
		--prefix=/usr $(LOG_MUTE)
	 $(MAKE) $(LOG_MUTE)
	 $(MAKE) install DESTDIR=$(nnshark_PKGROOT) $(LOG_MUTE)
	 $(call fbprint_d,"nnshark")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/ml/nnshark/debian. Requires 'make nnshark' to have
# populated the recipe pkgroot first.
nnshark_deb: nnshark
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/ml/nnshark
