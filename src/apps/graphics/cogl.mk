# Copyright 2023,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause


# Cogl is a small open source library for using 3D graphics hardware for rendering.
# https://gitlab.gnome.org/GNOME/cogl

# clutter-1.0 depends on cogl-1.0
#
# Yocto-like out-of-tree build. DEPENDS: the SoC graphics stack plus libdrm and
# wayland_protocols. Builds against a PRIVATE recipe-sysroot = base sysroot +
# dependency pkgroots and installs only into its own pkgroot (Yocto ${D}). The
# base sysroot is never modified. See include/pkgbuild.mk.

ifeq ($(CONFIG_SOC_IMX95),y)
  DEP_COGL = mali_imx
  DEP_COGL_LDFLAGS = -lmali -lEGL -lGLESv2 -lgbm
else
  DEP_COGL = gpu_viv
  DEP_COGL_LDFLAGS = -lGAL -lVSC -lGLESv2 -lgbm_viv
endif

$(eval $(call pkg_dirs,cogl))
# Dependent recipe: use a private recipe-sysroot assembled from base + deps.
cogl_SYSROOT := $(PKG_WORK_DIR)/cogl/recipe-sysroot

cogl: $(DEP_COGL) libdrm wayland_protocols
	@$(call download_repo,cogl,apps/graphics,submod)
	 $(call patch_apply,cogl,apps/graphics)
	 $(call fbprint_b,"cogl")
	 $(call pkg_make_sysroot,cogl,$(DEP_COGL) libdrm wayland_protocols)
	 $(call pkg_prepare_build,cogl)
	 cd $(cogl_B)
	 export CROSS=$(CROSS_COMPILE)
	 export CC="$(CROSS_COMPILE)gcc --sysroot=$(cogl_SYSROOT)"
	 export CFLAGS="--sysroot=$(cogl_SYSROOT) \
		-march=armv8-a+crc+crypto -mbranch-protection=standard -O2 \
		-fstack-protector-strong -D_FORTIFY_SOURCE=2 -Wformat \
		-Wformat-security -Werror=format-security -Wno-error=maybe-uninitialized \
		-Wno-error=deprecated-declarations -Wno-deprecated-declarations \
		-I$(cogl_SYSROOT)/usr/include/libdrm -I$(cogl_SYSROOT)/usr/include"
	 export LDFLAGS="--sysroot=$(cogl_SYSROOT) -L$(cogl_SYSROOT)/usr/lib -L$(cogl_SYSROOT)/usr/lib/aarch64-linux-gnu $(DEP_COGL_LDFLAGS)"
	 export PKG_CONFIG_SYSROOT_DIR=$(cogl_SYSROOT)
	 export PKG_CONFIG_LIBDIR=$(cogl_SYSROOT)/usr/lib/pkgconfig:$(cogl_SYSROOT)/usr/lib/aarch64-linux-gnu/pkgconfig
	 export NOCONFIGURE=1
	 $(cogl_S)/autogen.sh --prefix=/usr --host=aarch64-linux-gnu $(LOG_MUTE)
	 $(cogl_S)/configure \
	 	--host=aarch64-linux-gnu \
		--build=x86_64-linux-gnu \
		--prefix=/usr \
		--disable-silent-rules \
		--disable-dependency-tracking \
		--with-libtool-sysroot=$(cogl_SYSROOT) \
		--disable-introspection \
		--disable-gtk-doc \
		--enable-examples-install \
		--enable-cogl-pango \
		--enable-kms-egl-platform \
		--disable-null-egl-platform \
		--enable-wayland-egl-platform \
		--disable-xlib-egl-platform \
		--disable-gles1 \
		--disable-cairo \
		--disable-static \
		--enable-gles2 \
		--enable-gl \
		--enable-wayland-egl-server \
		--enable-nls $(LOG_MUTE)
	 sync
	 $(MAKE) $(LOG_MUTE)
	 DESTDIR=$(cogl_PKGROOT) $(MAKE) install $(LOG_MUTE)
	 $(call fbprint_d,"cogl")
