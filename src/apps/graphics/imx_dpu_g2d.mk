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



# Select DPU hardware version according to the target SoC / MACHINE.
ifeq ($(CONFIG_SOC_IMX95),y)
  BUILD_DPU_VERSION := 2
else ifeq ($(CONFIG_SOC_IMX8QMMEK),y)
  BUILD_DPU_VERSION := 1
else
  BUILD_DPU_VERSION := 1
endif


imx_dpu_g2d: libdrm
	@$(call download_repo,imx_dpu_g2d,apps/graphics)
	 $(call patch_apply,imx_dpu_g2d,apps/graphics)
	 $(call fbprint_b,"imx_dpu_g2d (BUILD_DPU_VERSION=$(BUILD_DPU_VERSION))")
	 export CC="$(CROSS_COMPILE)gcc --sysroot=$(RFSDIR)"
	 export PKG_CONFIG_SYSROOT_DIR=$(RFSDIR)
	 export PKG_CONFIG_PATH=$(RFSDIR)/usr/lib/pkgconfig:$(RFSDIR)/usr/share/pkgconfig
	 cd $(GRAPHICSDIR)/imx_dpu_g2d/source
	 $(MAKE) clean $(LOG_MUTE) || true
	 $(MAKE) BUILD_DPU_VERSION=$(BUILD_DPU_VERSION) $(LOG_MUTE)
	 mkdir -p $(DESTDIR)/usr/lib $(DESTDIR)/usr/include
	 cp -af $(GRAPHICSDIR)/imx_dpu_g2d/lib/lib*.so* $(DESTDIR)/usr/lib/
	 cp -af $(GRAPHICSDIR)/imx_dpu_g2d/include/* $(DESTDIR)/usr/include/
	 $(call fbprint_d,"imx_dpu_g2d")
