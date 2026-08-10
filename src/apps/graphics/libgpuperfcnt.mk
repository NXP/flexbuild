# Copyright 2021-2024,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause


# A library to retrieve i.MX GPU performance data
#
# Built from source (git) instead of the prebuilt .bin release, following the
# meta-imx recipe libgpuperfcnt_git.bb. Upstream uses cmake and selects one of
# two GPU backends via PACKAGECONFIG based on the target machine:
#
#   vivante (default)  - Vivante/GC GPU (i.MX 8 family: imx8mp, imx8qm, ...).
#                        DEPENDS on imx-gpu-viv for the GPU HAL headers
#                        (gc_hal.h). Yocto: PACKAGECONFIG[vivante].
#   mali    (imxmali)  - Arm Mali GPU (i.MX 95). Builds with -DMALI_GPU=1,
#                        which adds -DHAVE_GPU_MALI=1 and does NOT need the
#                        Vivante gc_hal headers or __VSI_HAL__. DEPENDS on
#                        mali-imx. Yocto: PACKAGECONFIG:imxmali = "mali".
#
# This recipe mirrors that split using the active CONFIG_SOC_* Kconfig:
#   - i.MX 95   -> mali backend  (dep: mali_imx, -DMALI_GPU=1)
#   - otherwise -> vivante backend (dep: gpu_viv, gc_hal headers + __VSI_HAL__)
#
# Either way the recipe builds against a PRIVATE recipe-sysroot = base sysroot
# + the backend prebuilt pkgroot and installs only into its own pkgroot (Yocto
# ${D}). The base sysroot is never modified. See include/pkgbuild.mk.

$(eval $(call pkg_dirs,libgpuperfcnt))

ifeq ($(CONFIG_SOC_IMX95),y)
  # i.MX 95: Arm Mali GPU backend.
  libgpuperfcnt_GPU_DEP    := mali_imx
  libgpuperfcnt_USE_MALI   := 1
else
  # i.MX 8 family and others: Vivante/GC GPU backend.
  libgpuperfcnt_GPU_DEP    := gpu_viv
  libgpuperfcnt_USE_MALI   :=
endif

# Vivante backend only: the Vivante GPU HAL headers (gc_hal.h, gc_hal_options.h,
# ...) are NOT shipped by the gpu_viv prebuilt package. They live only in the
# kernel Vivante GPU driver source (drivers/mxc/gpu-viv/hal/kernel/inc). Stage a
# private copy for this recipe and point VSI_GPU_INCLUDE_PATH at it. When cmake
# finds gc_hal.h there it defines __VSI_HAL__, which makes vivante.h include the
# headers by plain name (no "HAL/" prefix), matching this flat include dir.
libgpuperfcnt_HALINC := $(PKG_WORK_DIR)/libgpuperfcnt/gpu-hal-inc
libgpuperfcnt_KHALSRC := $(PKGDIR)/linux/linux/drivers/mxc/gpu-viv/hal/kernel/inc

libgpuperfcnt: $(libgpuperfcnt_GPU_DEP)
	@$(call download_repo,libgpuperfcnt,apps/graphics,submod)
	$(call patch_apply,libgpuperfcnt,apps/graphics)
	$(call fbprint_b,"libgpuperfcnt")
	$(call pkg_make_sysroot,libgpuperfcnt,$(libgpuperfcnt_GPU_DEP))
	$(call pkg_prepare_build,libgpuperfcnt)
ifeq ($(libgpuperfcnt_USE_MALI),1)
	# i.MX 95 / Mali backend: no Vivante HAL headers are needed. cmake is
	# driven with -DMALI_GPU=1 (adds -DHAVE_GPU_MALI=1); VSI_GPU_INCLUDE_PATH
	# and __VSI_HAL__ are not used on this path.
	export CC="$(CROSS_COMPILE)gcc --sysroot=$(libgpuperfcnt_SYSROOT)"
	export ARCH=arm64
	export OECORE_TARGET_SYSROOT=$(libgpuperfcnt_SYSROOT)
	export SDKTARGETSYSROOT=$(libgpuperfcnt_SYSROOT)
	cmake -S $(libgpuperfcnt_S) -B $(libgpuperfcnt_B) \
	       -DCMAKE_TOOLCHAIN_FILE=$(libgpuperfcnt_S)/cmake/OEToolchainConfig.cmake \
	       -DCMAKE_POLICY_VERSION_MINIMUM=3.5 \
	       -DENABLE_SHARED=ON \
	       -DMALI_GPU=1 $(LOG_MUTE)
else
	# i.MX 8 / Vivante backend: stage the Vivante GPU HAL headers from the
	# kernel gpu-viv driver source.
	test -f $(libgpuperfcnt_KHALSRC)/gc_hal.h || { echo "ERROR: Vivante HAL headers not found at $(libgpuperfcnt_KHALSRC); run 'make dl-kernel' first"; exit 1; }
	rm -rf $(libgpuperfcnt_HALINC)
	mkdir -p $(libgpuperfcnt_HALINC)/HAL
	cp -af $(libgpuperfcnt_KHALSRC)/gc_hal*.h $(libgpuperfcnt_KHALSRC)/gc_feature_database.h $(libgpuperfcnt_HALINC)/ 2>/dev/null || true
	if [ -d $(libgpuperfcnt_KHALSRC)/shared ]; then cp -af $(libgpuperfcnt_KHALSRC)/shared $(libgpuperfcnt_HALINC)/ 2>/dev/null || true; fi
	# Also mirror the headers under a HAL/ subdir. vivante.h uses
	# #include "HAL/gc_hal_options.h" unless __VSI_HAL__ is defined, so having
	# both the flat copy (for cmake find_path / gc_hal cross includes) and the
	# HAL/-prefixed copy makes the recipe build regardless of that define.
	cp -af $(libgpuperfcnt_KHALSRC)/gc_hal*.h $(libgpuperfcnt_KHALSRC)/gc_feature_database.h $(libgpuperfcnt_HALINC)/HAL/ 2>/dev/null || true
	# The cmake test uses $ENV{ARCH} ("arm64x") to select the aarch64 branch
	# and requires VSI_GPU_INCLUDE_PATH to point at the dir containing gc_hal.h.
	export CC="$(CROSS_COMPILE)gcc --sysroot=$(libgpuperfcnt_SYSROOT)"
	export ARCH=arm64
	export OECORE_TARGET_SYSROOT=$(libgpuperfcnt_SYSROOT)
	export SDKTARGETSYSROOT=$(libgpuperfcnt_SYSROOT)
	cmake -S $(libgpuperfcnt_S) -B $(libgpuperfcnt_B) \
	       -DCMAKE_TOOLCHAIN_FILE=$(libgpuperfcnt_S)/cmake/OEToolchainConfig.cmake \
	       -DCMAKE_POLICY_VERSION_MINIMUM=3.5 \
	       -DENABLE_SHARED=ON \
	       -DCMAKE_C_FLAGS="-D__VSI_HAL__" \
	       -DVSI_GPU_INCLUDE_PATH=$(libgpuperfcnt_HALINC) $(LOG_MUTE)
endif
	$(MAKE) -C $(libgpuperfcnt_B) $(LOG_MUTE)
	DESTDIR=$(libgpuperfcnt_PKGROOT) $(MAKE) -C $(libgpuperfcnt_B) install $(LOG_MUTE)
	# The install only ships the versioned runtime library (libgpuperfcnt.so.1.4.0).
	# Create the dev symlinks (.so.1 and .so) so downstream recipes (gputop) can
	# find_path(libgpuperfcnt.so) and link against -lgpuperfcnt.
	if [ -d $(libgpuperfcnt_PKGROOT)/usr/local/lib ]; then \
		cd $(libgpuperfcnt_PKGROOT)/usr/local/lib; \
		sofile=$$(ls libgpuperfcnt.so.* 2>/dev/null | head -1); \
		if [ -n "$$sofile" ]; then \
			ln -sf $$sofile libgpuperfcnt.so.1; \
			ln -sf libgpuperfcnt.so.1 libgpuperfcnt.so; \
		fi; \
	fi
	# do_install:append in the recipe installs the man pages.
	if [ -d $(libgpuperfcnt_S)/man ]; then \
		mkdir -p $(libgpuperfcnt_PKGROOT)/usr/share/man/man3; \
		install -m 0644 $(libgpuperfcnt_S)/man/* $(libgpuperfcnt_PKGROOT)/usr/share/man/man3/ || true; \
	fi
	$(call fbprint_d,"libgpuperfcnt")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/graphics/libgpuperfcnt/debian. Requires 'make libgpuperfcnt' to have
# populated the recipe pkgroot first.
libgpuperfcnt_deb: libgpuperfcnt
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/graphics/libgpuperfcnt $(if $(filter y,$(CONFIG_SOC_IMX95)),imx95,imx8)
