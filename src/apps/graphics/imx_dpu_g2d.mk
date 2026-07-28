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


# Select DPU hardware version and dependencies according to the target SoC.
# DPU v1 (imx8qm) additionally uses OpenCL for color conversion (includes
# <CL/cl.h>, links -lOpenCL); those OpenCL headers and libOpenCL come from the
# gpu_viv prebuilt package, so v1 depends on "libdrm gpu_viv". DPU v2 (imx95)
# does not use OpenCL and only depends on libdrm.
ifeq ($(CONFIG_SOC_IMX95),y)
  BUILD_DPU_VERSION := 2
  DEP_IMX_DPU_G2D := libdrm
else
  BUILD_DPU_VERSION := 1
  DEP_IMX_DPU_G2D := libdrm gpu_viv
endif


$(eval $(call pkg_dirs,imx_dpu_g2d))

# The DPU sources include NXP kernel uapi headers via an "imx/" path prefix:
#   os/linux/g2d_allocator_dmabuf.c: #include <imx/linux/dma-buf.h>
#   dpuv2/include/imxdpuv2_be.h:     #include <imx/drm/imx_drm.h>
# These are provided by the kheader recipe, which installs the exported kernel
# UAPI headers into its pkgroot (usr/include/{linux,drm}/). We add $(KHEADER_FILE)
# as a prerequisite and stage those headers into the recipe-sysroot under the
# expected "imx/" prefix (usr/include/imx/{linux,drm}/) so <imx/...> resolves.

imx_dpu_g2d: $(DEP_IMX_DPU_G2D) $(KHEADER_FILE)
	@$(call download_repo,imx_dpu_g2d,apps/graphics)
	 $(call patch_apply,imx_dpu_g2d,apps/graphics)
	 $(call fbprint_b,imx_dpu_g2d BUILD_DPU_VERSION=$(BUILD_DPU_VERSION))
	 $(call pkg_make_sysroot,imx_dpu_g2d,$(DEP_IMX_DPU_G2D))
	 $(call pkg_prepare_build,imx_dpu_g2d)
	 mkdir -p $(imx_dpu_g2d_SYSROOT)/usr/include/imx/linux $(imx_dpu_g2d_SYSROOT)/usr/include/imx/drm
	 cp -af --remove-destination $(PKG_PKGROOT_DIR)/kheader/usr/include/linux/. \
	     $(imx_dpu_g2d_SYSROOT)/usr/include/imx/linux/ 2>/dev/null || true
	 cp -af --remove-destination $(PKG_PKGROOT_DIR)/kheader/usr/include/drm/. \
	     $(imx_dpu_g2d_SYSROOT)/usr/include/imx/drm/ 2>/dev/null || true
	 export CC="$(CROSS_COMPILE)gcc --sysroot=$(imx_dpu_g2d_SYSROOT)"
	 export PKG_CONFIG_SYSROOT_DIR=$(imx_dpu_g2d_SYSROOT)
	 export PKG_CONFIG_PATH=$(imx_dpu_g2d_SYSROOT)/usr/lib/pkgconfig:$(imx_dpu_g2d_SYSROOT)/usr/share/pkgconfig
	 # The upstream Makefile has no O=/VPATH support: it compiles objects into
	 # the current directory and copies the library up to ../lib/. To keep the
	 # source tree clean and build out-of-tree, stage the whole source tree
	 # (source/ plus its sibling include/ and lib/ dirs) into the build dir and
	 # run make from there. Objects and the produced library land under
	 # $(imx_dpu_g2d_B), not in the read-only source tree.
	 cp -af $(imx_dpu_g2d_S)/. $(imx_dpu_g2d_B)/
	 cd $(imx_dpu_g2d_B)/source
	 $(MAKE) clean $(LOG_MUTE) || true
	 $(MAKE) BUILD_DPU_VERSION=$(BUILD_DPU_VERSION) $(LOG_MUTE)
	 mkdir -p $(imx_dpu_g2d_PKGROOT)/usr/lib $(imx_dpu_g2d_PKGROOT)/usr/include
	 cp -af $(imx_dpu_g2d_B)/lib/lib*.so* $(imx_dpu_g2d_PKGROOT)/usr/lib/
	 cp -af $(imx_dpu_g2d_B)/include/* $(imx_dpu_g2d_PKGROOT)/usr/include/
	 $(call fbprint_d,"imx_dpu_g2d")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/graphics/imx_dpu_g2d/debian. Requires 'make imx_dpu_g2d' to have
# populated the recipe pkgroot first.
imx_dpu_g2d_deb: imx_dpu_g2d
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/graphics/imx_dpu_g2d
