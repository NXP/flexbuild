# Copyright 2017-2023,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause

# Set of sample applications for i.MX G2D


# PXP on imx93
# DPU on imx8dx, imx8qxp, imx8qm
# GPU on others
#
# Yocto-like out-of-tree build. DEPENDS: the SoC-specific G2D provider(s).
# Builds against a PRIVATE recipe-sysroot = base sysroot + dependency pkgroots
# and installs only into its own pkgroot (Yocto ${D}). The base sysroot is
# never modified. See include/pkgbuild.mk.

ifeq ($(CONFIG_SOC_IMX95),y)
	DEP_G2D = imx_dpu_g2d
	BUILD_IMPLEMENTATION = dpu95
else ifeq ($(CONFIG_SOC_IMX93),y)
	DEP_G2D = imx_pxp_g2d
	BUILD_IMPLEMENTATION = pxp
else ifeq ($(CONFIG_SOC_IMX8M),y)
	DEP_G2D = imx_gpu_g2d gpu_viv
	BUILD_IMPLEMENTATION = gpu-drm
else ifeq ($(CONFIG_SOC_IMX8QM),y)
	DEP_G2D = imx_dpu_g2d
	BUILD_IMPLEMENTATION = dpu
else
	$(error imx_g2d_samples: unsupported platform (no G2D provider for this SoC))
endif

$(eval $(call pkg_dirs,imx_g2d_samples))

imx_g2d_samples: $(DEP_G2D)
	@$(call download_repo,imx_g2d_samples,apps/graphics)
	$(call patch_apply,imx_g2d_samples,apps/graphics)
	$(call fbprint_b,"imx_g2d_samples for $(BUILD_IMPLEMENTATION)")
	$(call pkg_make_sysroot,imx_g2d_samples,$(DEP_G2D))
	$(call pkg_prepare_build,imx_g2d_samples)
	cd $(imx_g2d_samples_S)
	export CC="$(CROSS_COMPILE)gcc --sysroot=$(imx_g2d_samples_SYSROOT)"
	export BUILD_IMPLEMENTATION=$(BUILD_IMPLEMENTATION)
	export SDKTARGETSYSROOT=$(imx_g2d_samples_SYSROOT)
	export CFLAGS="-I$(imx_g2d_samples_SYSROOT)/usr/include"
	# libg2d.so references floor/floorf but its DT_NEEDED does not list libm,
	# and the per-test sub-Makefiles link -lg2d without -lm. Modern binutils
	# refuses to auto-resolve a shared library's own undefined symbols, so the
	# link fails. Allow ld to defer libg2d's undefined symbols to runtime.
	export LDFLAGS="-L$(imx_g2d_samples_SYSROOT)/usr/lib -Wl,-rpath-link=$(imx_g2d_samples_SYSROOT)/usr/lib -Wl,--allow-shlib-undefined"
	# Make pkg-config resolve against the private recipe-sysroot so the
	# wayland_* sub-Makefiles emit -I/-L paths consistent with --sysroot.
	# Otherwise setup.env points these at the BASE sysroot and the injected
	# absolute -L<base>/usr/lib/aarch64-linux-gnu breaks ld's --sysroot
	# handling of the libc.so linker script (cannot find libc.so.6 etc.).
	export PKG_CONFIG_SYSROOT_DIR=$(imx_g2d_samples_SYSROOT)
	export PKG_CONFIG_PATH=$(imx_g2d_samples_SYSROOT)/usr/lib/pkgconfig:$(imx_g2d_samples_SYSROOT)/usr/lib/aarch64-linux-gnu/pkgconfig:$(imx_g2d_samples_SYSROOT)/usr/share/pkgconfig
	export LD_LIBRARY_PATH=$(imx_g2d_samples_SYSROOT)/usr/lib:$(imx_g2d_samples_SYSROOT)/usr/lib/aarch64-linux-gnu
	$(MAKE) clean $(LOG_MUTE) || :
	$(MAKE) $(LOG_MUTE)
	$(MAKE) install DESTDIR=$(imx_g2d_samples_PKGROOT) $(LOG_MUTE)
	$(call fbprint_d,"imx_g2d_samples")


# Package the built runtime into a Debian .deb using the control dir under
# src/apps/graphics/imx_g2d_samples/debian. Requires 'make imx_g2d_samples' to have
# populated the recipe pkgroot first.
# Pass 'imx8m' as the platform tag for i.MX8M SoCs so imx8mp and imx8mm build
# into the same Debian package; leave it empty for other SoCs so build_deb.sh
# derives the platform tag from the active MACHINE.
imx_g2d_samples_deb: imx_g2d_samples
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/graphics/imx_g2d_samples $(if $(filter y,$(CONFIG_SOC_IMX8M)),imx8m,)

