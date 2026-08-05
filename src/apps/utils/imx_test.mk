# Copyright 2023-2024,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause

# Unit tests for the i.MX BSP
#
# Yocto-like out-of-tree build. DEPENDS: libdrm, alsa_lib. Builds against a
# PRIVATE recipe-sysroot = base sysroot + dependency pkgroots and installs only
# into its own pkgroot (Yocto ${D}). The base sysroot is never modified.
# See include/pkgbuild.mk.

IMX_TEST_PLAT = IMX8

$(eval $(call pkg_dirs,imx_test,apps/utils))
# Dependent recipe: use a private recipe-sysroot assembled from base + deps.
imx_test_KUAPIINC := $(imx_test_SYSROOT)/usr/include-kuapi

imx_test: $(KHEADER_FILE)
#imx_test: libdrm alsa_lib $(KHEADER_FILE)
	@$(call download_repo,imx_test,apps/utils)
	 $(call patch_apply,imx_test,apps/utils)
	 $(call fbprint_b,"imx_test")
	 $(call pkg_make_sysroot,imx_test,libdrm alsa_lib)
	 $(call pkg_prepare_build,imx_test)
	 # mxc_asrc_test.c uses NXP compress-offload extensions (SNDRV_COMPRESS_TASK_*,
	 # snd_codec.pcm_format, snd_codec_options.src_d, snd_codec_desc.src) and
	 # mxc_v4l2_vpu_test uses NXP dma-buf extensions (struct dma_buf_phys,
	 # DMA_BUF_IOCTL_PHYS) that exist only in the NXP kernel uapi headers. The base
	 # sysroot ships older copies and the toolchain built-in dir
	 # (/usr/aarch64-linux-gnu/include/{sound,linux}) also has older copies that GCC
	 # searches BEFORE the sysroot usr/include, so overlaying at usr/include would be
	 # shadowed. Stage the NXP kernel headers into a non-standard include dir and add a
	 # plain -I (searched before built-in dirs).
	 mkdir -p $(imx_test_KUAPIINC)
	 cp -af --remove-destination $(PKG_PKGROOT_DIR)/kheader/usr/include/sound $(imx_test_KUAPIINC)/ 2>/dev/null || true
	 cp -af --remove-destination $(PKG_PKGROOT_DIR)/kheader/usr/include/linux $(imx_test_KUAPIINC)/ 2>/dev/null || true
	 cd $(imx_test_S)
	 mkdir -p $(imx_test_PKGROOT)/opt/unit_tests
	 export CC="$(CROSS_COMPILE)gcc --sysroot=$(imx_test_SYSROOT) -I$(imx_test_KUAPIINC) -I$(imx_test_SYSROOT)/usr/include -O2 -pipe -g"
	 V=0 VERBOSE='' SDKTARGETSYSROOT=$(imx_test_SYSROOT) PLATFORM=$(IMX_TEST_PLAT) $(MAKE) $(LOG_MUTE)
	 $(MAKE) install DESTDIR=$(imx_test_PKGROOT)/opt/unit_tests PLATFORM=$(IMX_TEST_PLAT) $(LOG_MUTE)
	 $(call fbprint_d,"imx_test")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/utils/imx_test/debian. Requires 'make imx_test' to have
# populated the recipe pkgroot first.
imx_test_deb: imx_test
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/utils/imx_test
