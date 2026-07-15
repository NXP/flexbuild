# Copyright 2021-2023,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause


# G2D library using i.MX DPU, built from source.
#
# DEPENDS: libdrm
#
# The DPU blitter engine has two hardware versions. The library is compiled
# from a single source tree (nxp-imx/imx-dpu-g2d) and the DPU version is
# selected at build time via BUILD_DPU_VERSION based on the target MACHINE:
#   BUILD_DPU_VERSION=1 -> i.MX 8 Auto DPU (imx8qm/imx8qxp, e.g. imx8qmmek)
#   BUILD_DPU_VERSION=2 -> i.MX 95 DPU (imxmali)
#
# Note: DPU v1 (imx8qm) additionally links against OpenCL (-lOpenCL) and
# expects OpenCL headers; those are provided by the i.MX GPU stack on that SoC.
#
# Yocto-like out-of-tree build. This recipe depends on libdrm, so it builds
# against a PRIVATE recipe-sysroot = base sysroot + libdrm pkgroot and installs
# only into its own pkgroot (Yocto ${D}). The base sysroot is never modified.
# See include/pkgbuild.mk.


# Select DPU hardware version according to the target SoC / MACHINE.
ifeq ($(CONFIG_SOC_IMX95),y)
  BUILD_DPU_VERSION := 2
else ifeq ($(CONFIG_SOC_IMX8QMMEK),y)
  BUILD_DPU_VERSION := 1
else
  BUILD_DPU_VERSION := 1
endif

$(eval $(call pkg_dirs,imx_dpu_g2d))
# Dependent recipe: use a private recipe-sysroot assembled from base + deps.
imx_dpu_g2d_SYSROOT := $(PKG_WORK_DIR)/imx_dpu_g2d/recipe-sysroot

imx_dpu_g2d: libdrm
	@$(call download_repo,imx_dpu_g2d,apps/graphics)
	 $(call patch_apply,imx_dpu_g2d,apps/graphics)
	 $(call fbprint_b,"imx_dpu_g2d (BUILD_DPU_VERSION=$(BUILD_DPU_VERSION))")
	 $(call pkg_make_sysroot,imx_dpu_g2d,libdrm)
	 $(call pkg_prepare_build,imx_dpu_g2d)
	 export CC="$(CROSS_COMPILE)gcc --sysroot=$(imx_dpu_g2d_SYSROOT)"
	 export PKG_CONFIG_SYSROOT_DIR=$(imx_dpu_g2d_SYSROOT)
	 export PKG_CONFIG_PATH=$(imx_dpu_g2d_SYSROOT)/usr/lib/pkgconfig:$(imx_dpu_g2d_SYSROOT)/usr/share/pkgconfig
	 cd $(imx_dpu_g2d_S)/source
	 $(MAKE) clean $(LOG_MUTE) || true
	 $(MAKE) BUILD_DPU_VERSION=$(BUILD_DPU_VERSION) $(LOG_MUTE)
	 mkdir -p $(imx_dpu_g2d_PKGROOT)/usr/lib $(imx_dpu_g2d_PKGROOT)/usr/include
	 cp -af $(imx_dpu_g2d_S)/lib/lib*.so* $(imx_dpu_g2d_PKGROOT)/usr/lib/
	 cp -af $(imx_dpu_g2d_S)/include/* $(imx_dpu_g2d_PKGROOT)/usr/include/
	 $(call fbprint_d,"imx_dpu_g2d")
