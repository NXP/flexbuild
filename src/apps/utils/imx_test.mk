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
imx_test_SYSROOT := $(PKG_WORK_DIR)/imx_test/recipe-sysroot

imx_test: libdrm alsa_lib
	@$(call download_repo,imx_test,apps/utils)
	 $(call patch_apply,imx_test,apps/utils)
	 $(call fbprint_b,"imx_test")
	 $(call pkg_make_sysroot,imx_test,libdrm alsa_lib)
	 $(call pkg_prepare_build,imx_test)
	 cd $(imx_test_S)
	 mkdir -p $(imx_test_PKGROOT)/opt/unit_tests
	 export CC="$(CROSS_COMPILE)gcc --sysroot=$(imx_test_SYSROOT) -I$(imx_test_SYSROOT)/usr/include -O2 -pipe -g"
	 V=0 VERBOSE='' SDKTARGETSYSROOT=$(imx_test_SYSROOT) PLATFORM=$(IMX_TEST_PLAT) $(MAKE) $(LOG_MUTE)
	 $(MAKE) install DESTDIR=$(imx_test_PKGROOT)/opt/unit_tests PLATFORM=$(IMX_TEST_PLAT) $(LOG_MUTE)
	 $(call fbprint_d,"imx_test")
