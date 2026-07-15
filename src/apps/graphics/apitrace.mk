# Copyright 2024,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause


# Tools for tracing OpenGL, Direct3D, and other graphics APIs
# http://apitrace.github.io

# DEPEND: libwaffle-dev procps zlib1g-dev libpng-dev
#
# Yocto-like out-of-tree build. Needs the Vivante GPU stack for ENABLE_VIVANTE,
# so it DEPENDS on gpu_viv. Builds against a PRIVATE recipe-sysroot = base
# sysroot + gpu_viv pkgroot and installs only into its own pkgroot (Yocto ${D}).
# The base sysroot is never modified. See include/pkgbuild.mk.

$(eval $(call pkg_dirs,apitrace))
# Dependent recipe: use a private recipe-sysroot assembled from base + deps.
apitrace_SYSROOT := $(PKG_WORK_DIR)/apitrace/recipe-sysroot

apitrace: gpu_viv
	@$(call fbprint_b,"apitrace")
	 $(call download_repo,apitrace,apps/graphics)
	 $(call patch_apply,apitrace,apps/graphics)
	 $(call pkg_make_sysroot,apitrace,gpu_viv)
	 $(call pkg_prepare_build,apitrace)
	 mkdir -p $(apitrace_PKGROOT)/usr/lib/pkgconfig
	 cp -f $(FBDIR)/src/system/pkgconfig/libproc2.pc $(apitrace_PKGROOT)/usr/lib/pkgconfig/
	 export CC="$(CROSS_COMPILE)gcc -march=armv8-a+crc+crypto -mbranch-protection=standard --sysroot=$(apitrace_SYSROOT)"
	 export CXX="$(CROSS_COMPILE)g++ -march=armv8-a+crc+crypto -mbranch-protection=standard --sysroot=$(apitrace_SYSROOT)"
	 export PKG_CONFIG_SYSROOT_DIR=$(apitrace_SYSROOT)
	 export PKG_CONFIG_PATH=$(apitrace_SYSROOT)/usr/lib/aarch64-linux-gnu/pkgconfig:$(apitrace_SYSROOT)/usr/share/pkgconfig:$(apitrace_PKGROOT)/usr/lib/pkgconfig
	 cmake  -S $(apitrace_S) \
		-B $(apitrace_B) \
		-DCMAKE_INSTALL_PREFIX:PATH=/usr \
		-DCMAKE_INSTALL_LIBDIR:PATH=lib \
		-DPython3_ROOT_DIR=/usr/bin \
		-DENABLE_STATIC_LIBGCC=OFF \
		-DENABLE_STATIC_LIBSTDCXX=OFF \
		-DENABLE_EGL=ON \
		-DENABLE_GUI=OFF \
		-DENABLE_MULTIARCH=OFF \
		-DENABLE_VIVANTE=ON \
		-DENABLE_WAFFLE=ON \
		-DENABLE_X11=OFF \
		-DVivante_INC_SEARCH_PATH=$(apitrace_SYSROOT)/usr/include \
		-DVivante_LIB_SEARCH_PATH=$(apitrace_SYSROOT)/usr/lib \
		-DCMAKE_BUILD_TYPE=release $(LOG_MUTE)
	 VERBOSE=1 DESTDIR=$(apitrace_PKGROOT) cmake --build $(apitrace_B) --target install $(LOG_MUTE)
	 $(call fbprint_d,"apitrace")
