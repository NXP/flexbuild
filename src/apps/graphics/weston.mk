# Copyright 2017-2024,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause
#
# A lightweight and functional Wayland compositor.
#
# Weston is the reference implementation of a Wayland compositor
#
# http://wayland.freedesktop.org
#
# Yocto-like out-of-tree build. DEPENDS: the SoC-specific graphics stack plus
# libdrm and wayland_protocols. Builds against a PRIVATE recipe-sysroot = base
# sysroot + dependency pkgroots and installs only into its own pkgroot
# (Yocto ${D}). The base sysroot is never modified. See include/pkgbuild.mk.


ifeq ($(CONFIG_SOC_IMX95),y)
  DEP_WESTON = mali_imx imx_dpu_g2d
else ifeq ($(CONFIG_SOC_IMX8M),y)
  DEP_WESTON = gpu_viv imx_gpu_g2d
else ifeq ($(CONFIG_SOC_IMX8QMMEK),y)
  DEP_WESTON = gpu_viv imx_dpu_g2d
else ifeq ($(CONFIG_SOC_LS1028ARDB),y)
  DEP_WESTON = gpu_viv imx_gpu_g2d
else ifeq ($(CONFIG_SOC_IMX91),y)
  DEP_WESTON = imx_pxp_g2d
else ifeq ($(CONFIG_SOC_IMX93),y)
  DEP_WESTON = imx_pxp_g2d
else
  DEP_WESTON =
endif

$(eval $(call pkg_dirs,weston))
# Dependent recipe: use a private recipe-sysroot assembled from base + deps.
weston_SYSROOT := $(PKG_WORK_DIR)/weston/recipe-sysroot

weston: $(DEP_WESTON) libdrm wayland_protocols
	 @$(call download_repo,weston,apps/graphics)
	 $(call patch_apply,weston,apps/graphics)
	 $(call fbprint_b,"weston")
	 $(call pkg_make_sysroot,weston,$(DEP_WESTON) libdrm wayland_protocols)
	 $(call pkg_prepare_build,weston)
	 export PKG_CONFIG_LIBDIR=$(weston_SYSROOT)/usr/lib/aarch64-linux-gnu/pkgconfig:$(weston_SYSROOT)/usr/share/pkgconfig
	 export PKG_CONFIG_SYSROOT_DIR=$(weston_SYSROOT)
	 export LD_LIBRARY_PATH=$(weston_SYSROOT)/usr/lib/aarch64-linux-gnu:$(weston_SYSROOT)/usr/lib
	 sed -e 's%@TARGET_CROSS@%$(CROSS_COMPILE)%g' -e 's%@STAGING_DIR@%$(weston_SYSROOT)%g' \
	     -e 's%@DESTDIR@%$(weston_PKGROOT)%g' $(FBDIR)/src/system/meson.cross > $(weston_B)/meson.cross
	 sed 's%@STAGING_DIR@%$(FBDIR)%g' $(FBDIR)/src/system/meson.native > $(weston_B)/meson.native
	 PKG_CONFIG_LIBDIR="$(PKG_CONFIG_LIBDIR)" \
	 PKG_CONFIG_SYSROOT_DIR="$(PKG_CONFIG_SYSROOT_DIR)" \
	 PYTHONNOUSERSITE=y meson setup $(weston_B) $(weston_S) \
		--cross-file=$(weston_B)/meson.cross \
		--native-file=$(weston_B)/meson.native \
		--prefix=/usr --libdir=lib \
		--default-library=shared \
		--buildtype=release \
		-Dxwayland=true \
		-Dpipewire=false \
		-Dsimple-clients=all \
		-Ddemo-clients=true \
		-Drenderer-gl=true \
		-Dbackend-headless=false \
		-Dimage-jpeg=true \
		-Drenderer-g2d=true \
		-Dbackend-drm=true \
		-Dcolor-management-lcms=false \
		-Dbackend-pipewire=false \
		-Dbackend-rdp=false \
		-Dremoting=false \
		-Dscreenshare=true \
		-Dshell-desktop=true \
		-Dshell-fullscreen=true \
		-Dshell-ivi=true \
		-Dshell-kiosk=true \
		-Dsystemd=true \
		-Dbackend-drm-screencast-vaapi=false \
		-Dbackend-vnc=false \
		-Dbackend-wayland=false \
		-Dimage-webp=false \
		-Dbackend-x11=false \
		-Dc_args="-I$(weston_SYSROOT)/usr/include/drm -I$(weston_SYSROOT)/usr/share/ -I$(weston_SYSROOT)/usr/include -I$(weston_SYSROOT)/usr/local/include" \
		-Dc_link_args="-L$(weston_SYSROOT)/usr/lib -Wl,-rpath-link=$(weston_SYSROOT)/usr/lib -Wl,-rpath-link=$(weston_SYSROOT)/usr/lib/aarch64-linux-gnu" $(LOG_MUTE)
	 DESTDIR=$(weston_PKGROOT) ninja install -C $(weston_B) $(LOG_MUTE)
	 mkdir -p $(weston_PKGROOT)/etc/xdg/weston $(weston_PKGROOT)/etc/systemd/system/graphical.target.wants $(weston_PKGROOT)/etc/default
	 mkdir -p $(weston_PKGROOT)/usr/share/applications $(weston_PKGROOT)/usr/share/icons/hicolor/48x48/apps $(weston_PKGROOT)/lib/systemd/system
	 mkdir -p $(weston_PKGROOT)/etc/systemd/system/sockets.target.wants
	 mkdir -p $(weston_PKGROOT)/etc/pam.d/
	 cp -f $(FBDIR)/src/system/weston/weston.ini $(weston_PKGROOT)/etc/xdg/weston/weston.ini
	 install -m 644 $(FBDIR)/src/system/weston/weston $(weston_PKGROOT)/etc/default/weston
	 install -m 644 $(FBDIR)/src/system/weston/weston.service $(weston_PKGROOT)/lib/systemd/system/
	 install -m 644 $(FBDIR)/src/system/weston/weston-autologin $(weston_PKGROOT)/etc/pam.d/
	 install -m 644 $(FBDIR)/src/system/weston/weston.socket $(weston_PKGROOT)/lib/systemd/system/
	 ln -sf /lib/systemd/system/weston.socket $(weston_PKGROOT)/etc/systemd/system/sockets.target.wants/weston.socket
	 install -m 644 $(FBDIR)/src/system/weston/weston.png $(weston_PKGROOT)/usr/share/icons/hicolor/48x48/apps/weston.png
	 install -m 644 $(FBDIR)/src/system/weston/weston.desktop $(weston_PKGROOT)/usr/share/applications/weston.desktop
	 $(call fbprint_d,"weston")
