# Copyright 2023-2024,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause

# NNStreamer-Edge library
# Remote source nodes for NNStreamer pipelines without GStreamer dependencies

# NNStreamer LICENSE: Apache-2.0

# DEPENDS: gtest
#
# Yocto-like out-of-tree build. No package dependencies; the cross build
# reads from the read-only base sysroot and installs only into its own
# pkgroot (Yocto ${D}). Downstream nnstreamer consumes this pkgroot via its
# recipe-sysroot. The base sysroot is never modified. See include/pkgbuild.mk.

$(eval $(call pkg_dirs,nnstreamer_edge,apps/ml))

nnstreamer_edge:
	@$(call download_repo,nnstreamer_edge,apps/ml)
	$(call patch_apply,nnstreamer_edge,apps/ml)
	$(call fbprint_b,"nnstreamer_edge")
	$(call pkg_make_sysroot,nnstreamer_edge)
	$(call pkg_prepare_build,nnstreamer_edge)
	cd $(nnstreamer_edge_S)
	export CC="$(CROSS_COMPILE)gcc --sysroot=$(nnstreamer_edge_SYSROOT)"
	export CXX="$(CROSS_COMPILE)g++ --sysroot=$(nnstreamer_edge_SYSROOT)"
	export PKG_CONFIG_LIBDIR=$(nnstreamer_edge_SYSROOT)/usr/lib/aarch64-linux-gnu/pkgconfig
	export PKG_CONFIG_PATH=$(nnstreamer_edge_SYSROOT)/usr/share/pkgconfig
	cmake  -S $(nnstreamer_edge_S) \
		-B $(nnstreamer_edge_B) \
		-DCMAKE_BUILD_TYPE=release \
		-DENABLE_TEST=OFF $(LOG_MUTE)
	cmake --build $(nnstreamer_edge_B) --target all $(LOG_MUTE)
	DESTDIR=$(nnstreamer_edge_PKGROOT) cmake --install $(nnstreamer_edge_B) --prefix /usr $(LOG_MUTE)
	mkdir -p $(nnstreamer_edge_PKGROOT)/usr/include $(nnstreamer_edge_PKGROOT)/usr/lib/pkgconfig
	mv $(nnstreamer_edge_PKGROOT)/usr/local/include/nnstreamer/*.h $(nnstreamer_edge_PKGROOT)/usr/include/
	mv $(nnstreamer_edge_PKGROOT)/pkgconfig/nnstreamer-edge.pc $(nnstreamer_edge_PKGROOT)/usr/lib/pkgconfig/
	rm -rf $(nnstreamer_edge_PKGROOT)/pkgconfig
	$(call fbprint_d,"nnstreamer_edge")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/ml/nnstreamer_edge/debian. Requires 'make nnstreamer_edge' to have
# populated the recipe pkgroot first.
nnstreamer_edge_deb: nnstreamer_edge
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/ml/nnstreamer_edge
