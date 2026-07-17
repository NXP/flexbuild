# Copyright 2017-2024,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause


$(eval $(call pkg_dirs,gst_python,apps/multimedia))
gst_python_SYSROOT := $(PKG_WORK_DIR)/gst_python/recipe-sysroot

#gst_python:
gst_python: gstreamer gst_plugins_base gst_plugins_bad libdrm
	@$(call dl_by_wget,gst_python_tar,gst-python.tar.xz)
	$(call pkg_make_sysroot,gst_python,gstreamer gst_plugins_base gst_plugins_bad libdrm)
	$(call pkg_prepare_build,gst_python)
	if [ ! -d "$(gst_python_S)" ]; then
		mkdir -p $(gst_python_S)
		tar xf $(FBDIR)/dl/gst-python.tar.xz --strip-components=1 --wildcards -C $(gst_python_S)
	fi
	$(call fbprint_b,"gst_python")
	cd $(gst_python_S)
	sed -e 's%@TARGET_CROSS@%$(CROSS_COMPILE)%g' -e 's%@STAGING_DIR@%$(gst_python_SYSROOT)%g' \
		-e 's%@DESTDIR@%$(gst_python_PKGROOT)%g' $(FBDIR)/src/system/meson.cross > meson.cross
	export PYTHONPATH="$(gst_python_SYSROOT)/usr/lib/python3.13/site-packages:$$PYTHONPATH"
	export CC="$(CROSS_COMPILE)gcc --sysroot=$(gst_python_SYSROOT)"
	export CXX="$(CROSS_COMPILE)g++ --sysroot=$(gst_python_SYSROOT)"
	mkdir -p $(gst_python_SYSROOT)/usr/lib
	# libgstbase/libgstanalytics and their headers are provided by the gstreamer
	# dependency and were already merged into the recipe-sysroot by pkg_make_sysroot
	# above. Source from the dependency pkgroot (guarded) rather than this recipe's
	# own pkgroot, which pkg_prepare_build empties.
	cp -af $(gstreamer_PKGROOT)/usr/lib/libgstbase-1.0.so* $(gst_python_SYSROOT)/usr/lib/ 2>/dev/null || true
	cp -af $(gstreamer_PKGROOT)/usr/lib/libgstanalytics-1.0.so* $(gst_python_SYSROOT)/usr/lib/ 2>/dev/null || true
	mkdir -p $(gst_python_SYSROOT)/usr/include/gstreamer-1.0/gst/analytics/
	cp -af $(gstreamer_PKGROOT)/usr/include/gstreamer-1.0/gst/analytics/* \
         $(gst_python_SYSROOT)/usr/include/gstreamer-1.0/gst/analytics/ 2>/dev/null || true
	meson setup $(gst_python_B) \
		-Dtests=disabled \
		-Dplugin=enabled \
		-Dlibpython-dir=$(gst_python_SYSROOT)/usr/lib \
		--prefix=/usr \
		--buildtype=plain \
		--cross-file meson.cross \
		--libdir=lib \
		--wrap-mode=nodownload $(LOG_MUTE)
	DESTDIR=$(gst_python_PKGROOT) ninja -j1 -C $(gst_python_B) install -v $(LOG_MUTE)
	mkdir -p $(gst_python_PKGROOT)/usr/lib/python3/dist-packages/gi/overrides
	mv $(gst_python_PKGROOT)/usr/lib/python3/dist-packages/gi/overrides/_gi_gst_analytics.cpython-313-x86_64-linux-gnu.so \
		$(gst_python_PKGROOT)/usr/lib/python3/dist-packages/gi/overrides/_gi_gst_analytics.cpython-313-aarch64-linux-gnu.so
	mv $(gst_python_PKGROOT)/usr/lib/python3/dist-packages/gi/overrides/_gi_gst.cpython-313-x86_64-linux-gnu.so \
		$(gst_python_PKGROOT)/usr/lib/python3/dist-packages/gi/overrides/_gi_gst.cpython-313-aarch64-linux-gnu.so
	$(call fbprint_d,"gst_python")
