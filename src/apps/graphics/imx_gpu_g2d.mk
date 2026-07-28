# Copyright 2021-2024,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause


# GPU G2D library and apps for i.MX with 2D GPU (Vivante)
#
# GC520L                            -> imx-gpu-g2d : 8mm, 8mp, 8ulp
#
# Built from source (git) instead of the prebuilt .bin release, following the
# meta-imx recipe imx-gpu-g2d_git.bb. Upstream builds a plain Makefile in the
# source/ subdir and DEPENDS on imx-gpu-viv (provides libGAL and the GPU HAL
# headers). In flexbuild that dependency is the gpu_viv prebuilt package, so
# this recipe builds against a PRIVATE recipe-sysroot = base sysroot + gpu_viv
# pkgroot and installs only into its own pkgroot (Yocto ${D}). The base sysroot
# is never modified. See include/pkgbuild.mk.

$(eval $(call pkg_dirs,imx_gpu_g2d))
# Dependent recipe: use a private recipe-sysroot assembled from base + deps.
# The Vivante userspace HAL headers (gc_hal.h and friends) are NOT shipped by
# the gpu_viv prebuilt binary package. In this SDK the authoritative copy of
# those headers lives in the kernel Vivante GPU driver tree. Stage them into
# the recipe-sysroot under usr/include/HAL, where the g2d Makefile expects
# them (-I $(ROOTFS_USR)/include/HAL).
imx_gpu_g2d_HALINC := $(KERNEL_PATH)/drivers/mxc/gpu-viv/hal/kernel/inc
# g2d_allocator.c uses struct dma_buf_phys and DMA_BUF_IOCTL_PHYS, which are
# NXP extensions in the kernel uapi dma-buf.h. The cross toolchain sysroot
# ships an upstream dma-buf.h without them, so stage the NXP kernel copy.
imx_gpu_g2d_UAPIDMABUF := $(KERNEL_PATH)/include/uapi/linux/dma-buf.h


imx_gpu_g2d: gpu_viv
	@$(call download_repo,imx_gpu_g2d,apps/graphics,submod)
	$(call patch_apply,imx_gpu_g2d,apps/graphics)
	$(call fbprint_b,"imx_gpu_g2d")
	$(call pkg_make_sysroot,imx_gpu_g2d,gpu_viv)
	$(call pkg_prepare_build,imx_gpu_g2d)
	test -f $(imx_gpu_g2d_HALINC)/gc_hal.h || { echo "ERROR: Vivante HAL headers not found at $(imx_gpu_g2d_HALINC); kernel source required for imx_gpu_g2d"; exit 1; }
	mkdir -p $(imx_gpu_g2d_SYSROOT)/usr/include/HAL
	# Copy the whole inc tree (headers plus the shared/ subdir that
	# gc_hal_types.h includes via "shared/gc_hal_types_shared.h").
	cp -af $(imx_gpu_g2d_HALINC)/. $(imx_gpu_g2d_SYSROOT)/usr/include/HAL/
	# The kernel HAL headers in this SDK are an older revision that predates
	# gcoHAL_FlushCommand, but the userspace libGAL.so shipped by the gpu_viv
	# prebuilt exports the symbol. g2d.c (g2d_create_fence_fd) calls it, so
	# inject the missing prototype into the staged copy to match the library.
	if ! grep -q "gcoHAL_FlushCommand" $(imx_gpu_g2d_SYSROOT)/usr/include/HAL/gc_hal_base.h; then \
	    printf '\ngceSTATUS gcoHAL_FlushCommand(IN gcoHAL Hal);\n' >> $(imx_gpu_g2d_SYSROOT)/usr/include/HAL/gc_hal_base.h; \
	fi
	# os/linux/g2d_allocator.c uses struct dma_buf_phys and DMA_BUF_IOCTL_PHYS,
	# NXP extensions found only in the kernel uapi dma-buf.h. It is included as
	# <linux/dma-buf.h>. GCC treats the sysroot's usr/include as a system dir
	# and reorders it AFTER the toolchain built-in dir, so overlaying it there
	# is shadowed by the toolchain's upstream dma-buf.h. Instead stage the NXP
	# header under the HAL include dir (HAL/linux/dma-buf.h): the g2d Makefile
	# passes "-I .../include/HAL" as a plain (non-system) -I, which is searched
	# before the built-in dirs, so <linux/dma-buf.h> resolves to the NXP copy.
	test -f $(imx_gpu_g2d_UAPIDMABUF) || { echo "ERROR: kernel uapi dma-buf.h not found at $(imx_gpu_g2d_UAPIDMABUF); kernel source required for imx_gpu_g2d"; exit 1; }
	mkdir -p $(imx_gpu_g2d_SYSROOT)/usr/include/HAL/linux
	cp -af $(imx_gpu_g2d_UAPIDMABUF) $(imx_gpu_g2d_SYSROOT)/usr/include/HAL/linux/dma-buf.h
	# EXTRA_OEMAKE from the recipe: ARCH=arm64-yocto selects armv8, CPU_TYPE=0
	# YOCTO_BUILD=1 BUILD_HARD_VFP=1. ROOTFS_USR/ROOTFS point at the private
	# recipe-sysroot (base + gpu_viv, which supplies libGAL and HAL headers).
	# USE_OPENCL is disabled to avoid an extra OpenCL runtime dependency;
	# enable it only where the OpenCL headers/lib are available.
	export CC="$(CROSS_COMPILE)gcc --sysroot=$(imx_gpu_g2d_SYSROOT)"
	export PKG_CONFIG_SYSROOT_DIR=$(imx_gpu_g2d_SYSROOT)
	export PKG_CONFIG_PATH=$(imx_gpu_g2d_SYSROOT)/usr/lib/pkgconfig:$(imx_gpu_g2d_SYSROOT)/usr/share/pkgconfig
	cd $(imx_gpu_g2d_S)/source
	$(MAKE) clean $(LOG_MUTE) || true
	$(MAKE) ARCH=arm64-yocto CPU_TYPE=0 YOCTO_BUILD=1 BUILD_HARD_VFP=1 USE_OPENCL=0 \
		ROOTFS_USR=$(imx_gpu_g2d_SYSROOT)/usr ROOTFS=$(imx_gpu_g2d_SYSROOT) $(LOG_MUTE)
	# do_install: libraries land in ../lib, headers in ../include.
	mkdir -p $(imx_gpu_g2d_PKGROOT)/usr/lib $(imx_gpu_g2d_PKGROOT)/usr/include
	cp -af $(imx_gpu_g2d_S)/lib/lib*.so* $(imx_gpu_g2d_PKGROOT)/usr/lib/
	cp -af $(imx_gpu_g2d_S)/include/* $(imx_gpu_g2d_PKGROOT)/usr/include/
	$(call fbprint_d,"imx_gpu_g2d")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/graphics/imx_gpu_g2d/debian. Requires 'make imx_gpu_g2d' to have
# populated the recipe pkgroot first.
imx_gpu_g2d_deb: imx_gpu_g2d
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/graphics/imx_gpu_g2d
