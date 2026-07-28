# Copyright 2023-2024,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause

# G2D library using i.MX PXP on imx93
#
# Yocto-like out-of-tree build. DEPENDS: libdrm (plus kernel headers). Builds
# against a PRIVATE recipe-sysroot = base sysroot + libdrm pkgroot and installs
# only into its own pkgroot (Yocto ${D}). The base sysroot is never modified.
# See include/pkgbuild.mk.

$(eval $(call pkg_dirs,imx_pxp_g2d))

imx_pxp_g2d: libdrm $(KHEADER_FILE)
	@$(call download_repo,imx_pxp_g2d,apps/graphics)
	 $(call patch_apply,imx_pxp_g2d,apps/graphics)
	 $(call fbprint_b,"imx_pxp_g2d")
	 $(call pkg_make_sysroot,imx_pxp_g2d,libdrm)
	 $(call pkg_prepare_build,imx_pxp_g2d)
	 export CC="$(CROSS_COMPILE)gcc --sysroot=$(imx_pxp_g2d_SYSROOT)"
	 # The upstream Makefile has no O=/VPATH support: it compiles objects into
	 # the source directory. To keep the read-only source tree clean and build
	 # out-of-tree, stage the whole source tree into the build dir and run make
	 # from there. Objects and the produced library land under $(imx_pxp_g2d_B).
	 cp -af $(imx_pxp_g2d_S)/. $(imx_pxp_g2d_B)/
	 cd $(imx_pxp_g2d_B)
	 $(MAKE) clean $(LOG_MUTE)
	 # The cross-toolchain ships a stale UAPI copy at /usr/aarch64-linux-gnu/include
	 # that is searched before the recipe-sysroot. GCC dedups a plain
	 # -I<sysroot>/usr/include down to last (system) priority, so the stale
	 # linux/dma-buf.h (missing the NXP dma_buf_phys / DMA_BUF_IOCTL_PHYS
	 # extensions) shadows the correct sysroot header. Expose the sysroot UAPI
	 # headers through a NON-system overlay dir so -I keeps front priority.
	 # g2d.c includes NXP-only kernel uapi headers (linux/pxp_device.h,
	 # linux/pxp_dma.h) that are absent from both the toolchain built-in
	 # linux headers and the base Debian recipe-sysroot. Build a real overlay
	 # dir seeded from the sysroot UAPI linux headers, then overlay the NXP
	 # kernel uapi headers (kheader pkgroot) on top so the PXP headers resolve.
	 rm -rf $(PKG_WORK_DIR)/imx_pxp_g2d/uapi-include
	 mkdir -p $(PKG_WORK_DIR)/imx_pxp_g2d/uapi-include/linux
	 cp -af --remove-destination $(imx_pxp_g2d_SYSROOT)/usr/include/linux/. \
	     $(PKG_WORK_DIR)/imx_pxp_g2d/uapi-include/linux/ 2>/dev/null || true
	 cp -af --remove-destination $(PKG_PKGROOT_DIR)/kheader/usr/include/linux/. \
	     $(PKG_WORK_DIR)/imx_pxp_g2d/uapi-include/linux/ 2>/dev/null || true
	 $(MAKE) PLATFORM=IMX93 INCLUDE='-I$(PKG_WORK_DIR)/imx_pxp_g2d/uapi-include -I$(imx_pxp_g2d_SYSROOT)/usr/include' DEST_DIR=$(imx_pxp_g2d_PKGROOT) $(LOG_MUTE)
	 $(MAKE) DEST_DIR=$(imx_pxp_g2d_PKGROOT) install $(LOG_MUTE)
	 $(call fbprint_d,"imx_pxp_g2d")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/graphics/imx_pxp_g2d/debian. Requires 'make imx_pxp_g2d' to have
# populated the recipe pkgroot first.
imx_pxp_g2d_deb: imx_pxp_g2d
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/graphics/imx_pxp_g2d
