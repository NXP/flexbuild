# Copyright 2017-2024,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause


# Derive the tarball name automatically from the download URL defined in
# configs/sdk.yml (repo_gst_python_tar_url), so bumping the version only
# needs a single change in the YAML.
#
# NOTE: parse_yaml.py emits the URL into configs/.sdk.cfg wrapped in literal
# double quotes (repo_gst_python_tar_url="https://.../file.tar.xz"), and make
# imports that value verbatim - including the quotes. Strip any leading or
# trailing double quotes before $(notdir), otherwise the trailing quote is
# carried into the tarball name and later into the single-quoted flock string
# in dl_by_wget, producing an unbalanced quote and a bash syntax error.
gst_python_URL     := $(subst ",,$(repo_gst_python_tar_url))
gst_python_TARBALL := $(notdir $(gst_python_URL))


$(eval $(call pkg_dirs,gst_python,apps/multimedia))

#gst_python:
gst_python: gstreamer gst_plugins_base gst_plugins_bad libdrm
	@$(call dl_by_wget,gst_python_tar,$(gst_python_TARBALL))
	$(call pkg_make_sysroot,gst_python,gstreamer gst_plugins_base gst_plugins_bad libdrm)
	$(call pkg_prepare_build,gst_python)
	if [ ! -d "$(gst_python_S)" ]; then
		mkdir -p $(gst_python_S)
		tar xf $(FBDIR)/dl/$(gst_python_TARBALL) --strip-components=1 --wildcards -C $(gst_python_S)
	fi
	$(call fbprint_b,"gst_python")
	cd $(gst_python_S)
	sed -e 's%@TARGET_CROSS@%$(CROSS_COMPILE)%g' -e 's%@STAGING_DIR@%$(gst_python_SYSROOT)%g' \
		-e 's%@DESTDIR@%$(gst_python_PKGROOT)%g' $(FBDIR)/src/system/meson.cross > meson.cross
	export PYTHONPATH="$(gst_python_SYSROOT)/usr/lib/python3.13/site-packages:$$PYTHONPATH"
	export CC="$(CROSS_COMPILE)gcc --sysroot=$(gst_python_SYSROOT)"
	export CXX="$(CROSS_COMPILE)g++ --sysroot=$(gst_python_SYSROOT)"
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
	# The Python extension modules are built with the build host's EXT_SUFFIX
	# (e.g. cpython-313-x86_64-linux-gnu.so) because the cross Python reports the
	# host multiarch tuple. Rename any x86_64 extension modules to the aarch64
	# tuple so they load on the target. Looping over the actual files keeps this
	# robust to Python version bumps and to the exact set of modules installed.
	overrides=$(gst_python_PKGROOT)/usr/lib/python3/dist-packages/gi/overrides; \
	for so in $$overrides/*-x86_64-linux-gnu.so; do \
	    [ -e "$$so" ] || continue; \
	    mv "$$so" "$${so%-x86_64-linux-gnu.so}-aarch64-linux-gnu.so"; \
	done
	$(call fbprint_d,"gst_python")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/multimedia/gst_python/debian. Requires 'make gst_python' to have
# populated the recipe pkgroot first.
gst_python_deb: gst_python
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/multimedia/gst_python
