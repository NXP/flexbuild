# Copyright 2021-2023,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause


# Sample program to monitor i.MX GPU performance data
#
# Yocto-like out-of-tree build. DEPENDS: libgpuperfcnt. Builds against a
# PRIVATE recipe-sysroot = base sysroot + libgpuperfcnt pkgroot and installs
# only into its own pkgroot (Yocto ${D}). The base sysroot is never modified.
# See include/pkgbuild.mk.

$(eval $(call pkg_dirs,gputop))
# Dependent recipe: use a private recipe-sysroot assembled from base + deps.

# Upstream gputop selects the GPU backend at build time via the MALI_GPU cmake
# option (default OFF). With MALI_GPU=OFF gputop compiles the Vivante/GC code
# path (references vivante_ops and the Vivante perf_* symbols); with
# -DMALI_GPU=1 it defines HAVE_GPU_MALI=1 and compiles the Arm Mali path. This
# must match the backend libgpuperfcnt was built with, otherwise linking fails
# with undefined references to the perf_* / vivante_ops symbols.
#
# The meta-imx recipe mirrors this with PACKAGECONFIG:imxmali = "mali"
# (-DMALI_GPU=1). i.MX 95 carries the imxmali machine override, so gputop there
# must be built with -DMALI_GPU=1, matching libgpuperfcnt.mk:
#   - i.MX 95   -> Mali backend  (-DMALI_GPU=1)
#   - otherwise -> Vivante backend (default)
ifeq ($(CONFIG_SOC_IMX95),y)
  gputop_MALI_OPT := -DMALI_GPU=1
else
  gputop_MALI_OPT :=
endif

gputop: libgpuperfcnt
	@ $(call download_repo,gputop,apps/graphics)
	$(call patch_apply,gputop,apps/graphics)
	$(call fbprint_b,"gputop")
	$(call pkg_make_sysroot,gputop,libgpuperfcnt)
	$(call pkg_prepare_build,gputop)
	export CC="$(CROSS_COMPILE)gcc --sysroot=$(gputop_SYSROOT)"
	# The Mali backend adds a C++ source (gpuinfo_mali.cpp), so cmake links
	# gputop with the CXX compiler. Export the cross g++ as well, otherwise
	# the host g++/ld is used and fails with "Relocations in generic ELF
	# (EM: 183)" (aarch64 objects fed to the x86 host linker).
	export CXX="$(CROSS_COMPILE)g++ --sysroot=$(gputop_SYSROOT)"
	cmake -S $(gputop_S) -B $(gputop_B) \
	       -DCMAKE_TOOLCHAIN_FILE=$(gputop_S)/cmake/OEToolchainConfig.cmake \
	       $(gputop_MALI_OPT) \
	       -DGPUPERFCNT_INCLUDE_PATH=$(gputop_SYSROOT)/usr/local/include \
	       -DGPUPERFCNT_LIB_PATH=$(gputop_SYSROOT)/usr/local/lib $(LOG_MUTE)
	$(MAKE) -C $(gputop_B) $(LOG_MUTE)
	DESTDIR=$(gputop_PKGROOT) $(MAKE) -C $(gputop_B) install $(LOG_MUTE)
	mkdir -p $(gputop_PKGROOT)/usr/local/share/man/man8/
	install -m 0444 $(gputop_S)/man/* $(gputop_PKGROOT)/usr/local/share/man/man8/
	$(call fbprint_d,"gputop")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/graphics/gputop/debian. Requires 'make gputop' to have
# populated the recipe pkgroot first.
gputop_deb: gputop
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/graphics/gputop $(if $(filter y,$(CONFIG_SOC_IMX95)),imx95,imx8)
