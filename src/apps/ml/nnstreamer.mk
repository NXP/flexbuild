# Copyright 2024,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause


# NNStreamer - Stream Pipeline Paradigm for Neural Network Applications
# NNStreamer is a GStreamer plugin allowing to construct neural network applications with stream pipeline paradigm.
#
# Yocto-like out-of-tree build. DEPENDS: gst_plugins_base, tflite,
# nnstreamer_edge. Builds against a PRIVATE recipe-sysroot = base sysroot +
# dependency pkgroots and installs only into its own pkgroot (Yocto ${D}).
# The base sysroot is never modified. See include/pkgbuild.mk.

$(eval $(call pkg_dirs,nnstreamer,apps/ml))

# Kinara Ara-2 (PCIe NPU add-in card) NNStreamer filter support. Yocto enables
# it only for i.MX 8M Plus and i.MX 95 (PACKAGECONFIG:append:mx8mp/mx95 = ara2).
# When enabled, the ara2 tensor_filter needs the imx_nxp_ara2 SDK headers
# (usr/include/sdk_ara/dvapi.h) staged into the recipe-sysroot, so pull that
# package in as a dependency for those SoCs only.
ifeq ($(CONFIG_SOC_IMX8MPFRDM),y)
nnstreamer_ARA2      := -Dara2-support=enabled
nnstreamer_ARA2_DEPS := imx_nxp_ara2
else ifeq ($(CONFIG_SOC_IMX95_15X15_FRDM),y)
nnstreamer_ARA2      := -Dara2-support=enabled
nnstreamer_ARA2_DEPS := imx_nxp_ara2
else ifeq ($(CONFIG_SOC_IMX95_19X19_FRDM_PRO),y)
nnstreamer_ARA2      := -Dara2-support=enabled
nnstreamer_ARA2_DEPS := imx_nxp_ara2
else
nnstreamer_ARA2      := -Dara2-support=disabled
nnstreamer_ARA2_DEPS :=
endif

nnstreamer: gstreamer gst_plugins_base libdrm tflite flatbuffers nnstreamer_edge $(nnstreamer_ARA2_DEPS)
	@$(call download_repo,nnstreamer,apps/ml)
	 $(call patch_apply,nnstreamer,apps/ml)
	 $(call pkg_make_sysroot,nnstreamer,gstreamer gst_plugins_base libdrm tflite flatbuffers nnstreamer_edge $(nnstreamer_ARA2_DEPS))
	 $(call pkg_prepare_build,nnstreamer)

	 cd $(nnstreamer_S)
	 mkdir -p $(nnstreamer_PKGROOT)/usr/lib/pkgconfig
	 sed -e 's%@TARGET_CROSS@%$(CROSS_COMPILE)%g' -e 's%@STAGING_DIR@%$(nnstreamer_SYSROOT)%g' \
	     -e 's%@DESTDIR@%$(nnstreamer_PKGROOT)%g' $(FBDIR)/src/system/meson.cross > meson.cross
	 $(call fbprint_b,"nnstreamer")
	 export CC="$(CROSS_COMPILE)gcc --sysroot=$(nnstreamer_SYSROOT) -march=armv8-a+crc+crypto"
	 export CXX="$(CROSS_COMPILE)g++ --sysroot=$(nnstreamer_SYSROOT) -march=armv8-a+crc+crypto"
	 export CXXFLAGS="-O2 -pipe -g -fPIC -feliminate-unused-debug-types -fcanon-prefix-map"
	 meson setup $(nnstreamer_B) \
		--cross-file meson.cross \
		--prefix=/usr --buildtype=release \
		--strip \
		-Dc_args="-I$(nnstreamer_SYSROOT)/usr/include -I$(nnstreamer_SYSROOT)/usr/local/include -Wno-declaration-after-statement" \
		-Dcpp_args="-I$(nnstreamer_SYSROOT)/usr/include -I$(nnstreamer_SYSROOT)/usr/local/include \
				-I$(nnstreamer_SYSROOT)/usr/lib/aarch64-linux-gnu/python3-numpy/numpy/_core/include \
				-I$(tvm_S)/3rdparty/dmlc-core/include \
			    -I$(tflite_B)/abseil-cpp -I$(tflite_S) \
			    -Wno-error=comment -Wno-sign-compare -Wno-error=unused-parameter -Wno-error=redundant-decls" \
		-Dc_link_args="-L$(nnstreamer_SYSROOT)/usr/lib -L$(nnstreamer_SYSROOT)/usr/lib/aarch64-linux-gnu" \
		-Dcpp_link_args="-L$(nnstreamer_SYSROOT)/usr/lib -L$(nnstreamer_SYSROOT)/usr/lib/aarch64-linux-gnu" \
		-Denable-float16=true \
		-Denable-test=true \
		-Dinstall-test=true \
		-Dtflite2-custom-support=disabled \
		-Dflatbuf-support=disabled \
		-Dgrpc-support=disabled \
		-Dprotobuf-support=enabled \
		-Dpython3-support=enabled \
		-Dnnstreamer-edge-support=enabled \
		$(nnstreamer_ARA2) \
		-Dtflite2-support=enabled \
		-Dtvm-support=disabled $(LOG_MUTE)
	 DESTDIR=$(nnstreamer_PKGROOT) ninja -C $(nnstreamer_B) install $(LOG_MUTE)
	 $(call fbprint_d,"nnstreamer")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/ml/nnstreamer/debian. Requires 'make nnstreamer' to have
# populated the recipe pkgroot first.
nnstreamer_deb: nnstreamer
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/ml/nnstreamer
