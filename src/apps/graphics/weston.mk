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

# WESTON_DEB_PLATFORM is the platform tag override passed to build_deb.sh: for
# LS1028A and i.MX 8M the weston package shares the same i.MX 8M graphics stack,
# so it is set to "imx8m"; other SoCs leave it empty (build_deb.sh then derives
# the tag from the active MACHINE).
# WESTON_RENDERER_G2D drives the meson -Drenderer-g2d option below. It mirrors
# the Yocto meta-imx weston recipe (weston_15.0.1.imx.bb): the G2D renderer
# (PACKAGECONFIG imxg2d -> -Drenderer-g2d=true, DEPENDS virtual/libg2d) is only
# enabled for machines that actually provide a g2d library (PACKAGECONFIG_G2D is
# empty by default and set to imxg2d only for imxgpu2d/mx93-nxp-bsp/mx943-nxp-bsp).
# So it is true for every SoC that stages a g2d dependency in DEP_WESTON, and
# false for i.MX 91 (and any other SoC without a GPU/G2D block). Default to false.

ifeq ($(CONFIG_SOC_IMX95),y)
  DEP_WESTON = mali_imx imx_dpu_g2d
  WESTON_RENDERER_G2D = true
else ifeq ($(CONFIG_SOC_IMX8M),y)
  DEP_WESTON = gpu_viv imx_gpu_g2d
  WESTON_DEB_PLATFORM = imx8m
  WESTON_RENDERER_G2D = true
else ifeq ($(CONFIG_SOC_IMX8QMMEK),y)
  DEP_WESTON = gpu_viv imx_dpu_g2d
  WESTON_RENDERER_G2D = true
else ifeq ($(CONFIG_SOC_LS1028ARDB),y)
  DEP_WESTON = gpu_viv imx_gpu_g2d
  WESTON_DEB_PLATFORM = imx8m
  WESTON_RENDERER_G2D = true
else ifeq ($(CONFIG_SOC_IMX93),y)
  DEP_WESTON = imx_pxp_g2d
  WESTON_RENDERER_G2D = true
else
  # i.MX 91 (and any other SoC) has no GPU/G2D block: it has no Vivante/Mali
  # GPU and no PXP 2D engine (the PXP g2d recipe is i.MX 93 only, see
  # imx_pxp_g2d.mk PLATFORM=IMX93 and GFX_IMX_PXP_G2D in Kconfig). Weston runs
  # with the software pixman renderer, so there is no g2d/GPU dependency and the
  # G2D renderer must stay disabled (matches the Yocto recipe, which does not add
  # imxg2d to PACKAGECONFIG for i.MX 91). Leaving it on makes meson fail with
  # "C shared or static library 'g2d' not found".
  DEP_WESTON =
  WESTON_RENDERER_G2D = false
endif

# Dependent recipe: dependencies are declared at the pkg_make_sysroot call
# (consistent with every other src/apps recipe), which assembles the private
# recipe-sysroot (base + dep pkgroots).
$(eval $(call pkg_dirs,weston,apps/graphics))

weston: $(DEP_WESTON) libdrm wayland_protocols
	 @$(call download_repo,weston,apps/graphics)
	 $(call patch_apply,weston,apps/graphics)
	 $(call fbprint_b,"weston")
	 $(call pkg_make_sysroot,weston,$(DEP_WESTON) libdrm wayland_protocols)
	 # weston-imx is newer than the pinned wayland-protocols and expects a
	 # "chroma_location" entry in the color-representation surface error enum
	 # (WP_COLOR_REPRESENTATION_SURFACE_V1_ERROR_CHROMA_LOCATION). The staging
	 # color-representation-v1.xml in the sysroot lacks it, so wayland-scanner
	 # generates a header without that enumerator and the build fails. Add the
	 # missing entry (value 5) to the private recipe-sysroot copy only.
	 CR_XML=$(weston_SYSROOT)/usr/share/wayland-protocols/staging/color-representation/color-representation-v1.xml; \
	 if [ -f $$CR_XML ] && ! grep -q 'name="chroma_location" value="5"' $$CR_XML; then \
	     sed -i 's%\(summary="forbidden request on inert object"/>\)%\1\n      <entry name="chroma_location" value="5" summary="invalid chroma location"/>%' $$CR_XML; \
	 fi
	 $(call pkg_prepare_build,weston)
	 export PKG_CONFIG_LIBDIR=$(weston_SYSROOT)/usr/lib/aarch64-linux-gnu/pkgconfig:$(weston_SYSROOT)/usr/share/pkgconfig
	 export PKG_CONFIG_SYSROOT_DIR=$(weston_SYSROOT)
	 # setup.env sets PKG_CONFIG_PATH to the base sysroot, which pkg-config
	 # searches BEFORE PKG_CONFIG_LIBDIR. That base entry shadows the
	 # recipe-sysroot copies of packages (e.g. wayland-protocols 1.44 vs the
	 # 1.46 in the recipe-sysroot). Clear it so only the recipe-sysroot .pc
	 # files are used.
	 export PKG_CONFIG_PATH=
	 export LD_LIBRARY_PATH=$(weston_SYSROOT)/usr/lib/aarch64-linux-gnu:$(weston_SYSROOT)/usr/lib
	 sed -e 's%@TARGET_CROSS@%$(CROSS_COMPILE)%g' -e 's%@STAGING_DIR@%$(weston_SYSROOT)%g' \
	     -e 's%@DESTDIR@%$(weston_PKGROOT)%g' $(FBDIR)/src/system/meson.cross > $(weston_B)/meson.cross
	 sed 's%@STAGING_DIR@%$(FBDIR)%g' $(FBDIR)/src/system/meson.native > $(weston_B)/meson.native
	 # Meson options below are derived from the Yocto meta-imx weston recipe
	 # (weston_*.imx.bb, weston-imx-15.0.1). Most flags match the effective
	 # Yocto PACKAGECONFIG (backend-drm, renderer-gl, renderer-g2d, systemd,
	 # image-jpeg, deprecated-screenshare, shell-desktop/ivi/kiosk,
	 # deprecated-shell-fullscreen, simple-clients=all, demo-clients, and the
	 # disabled backends: wayland, x11, headless, rdp, vnc, remoting,
	 # color-management-lcms, image-webp, deprecated-backend-drm-screencast-vaapi).
	 #
	 # XWayland is ENABLED here (-Dxwayland=true), mirroring the Yocto
	 # PACKAGECONFIG[xwayland] = "-Dxwayland=true,...,libxcb libxcursor xwayland".
	 # This produces libweston-15/xwayland.so so weston can host X11 clients
	 # (e.g. the xterm splash used by launch_llm_edge_studio.sh). It requires the
	 # libxcb and libxcursor dev packages in the base sysroot at build time and
	 # the Xwayland server package on the target rootfs at runtime; weston.ini
	 # must also set xwayland=true under [core] to load the module.
	 #
	 # Intentional differences from the Yocto recipe (kept for the Debian
	 # recipe-sysroot, which does not stage the extra Yocto DEPENDS):
	 #   -Drenderer-vulkan=false  : Yocto default is true; disabled here because
	 #                              the Vulkan loader/glslang dev deps are not in
	 #                              the recipe-sysroot.
	 #   -Dbackend-pipewire=false : Yocto enables it on i.MX (PACKAGECONFIG_PIPEWIRE);
	 #                              disabled here as libpipewire-0.3 dev is not staged.
	 #   -Dshell-lua=false        : Yocto default is true; disabled here as the Lua
	 #                              dev dependency is not staged.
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
		-Drenderer-vulkan=false \
		-Dbackend-headless=false \
		-Dimage-jpeg=true \
		-Drenderer-g2d=$(WESTON_RENDERER_G2D) \
		-Dbackend-drm=true \
		-Dcolor-management-lcms=false \
		-Dbackend-pipewire=false \
		-Dbackend-rdp=false \
		-Dremoting=false \
		-Ddeprecated-screenshare=true \
		-Dshell-desktop=true \
		-Ddeprecated-shell-fullscreen=true \
		-Dshell-ivi=true \
		-Dshell-kiosk=true \
		-Dshell-lua=false \
		-Dsystemd=true \
		-Ddeprecated-backend-drm-screencast-vaapi=false \
		-Dbackend-vnc=false \
		-Dbackend-wayland=false \
		-Dimage-webp=false \
		-Dbackend-x11=false \
		-Dc_args="-I$(weston_SYSROOT)/usr/include/drm -I$(weston_SYSROOT)/usr/share/ -I$(weston_SYSROOT)/usr/include -I$(weston_SYSROOT)/usr/local/include" \
		-Dc_link_args="-L$(weston_SYSROOT)/usr/lib -Wl,-rpath-link=$(weston_SYSROOT)/usr/lib -Wl,-rpath-link=$(weston_SYSROOT)/usr/lib/aarch64-linux-gnu" $(LOG_MUTE)
	 DESTDIR=$(weston_PKGROOT) ninja install -C $(weston_B) $(LOG_MUTE)
	 # weston installs its helper clients under /usr/libexec (e.g.
	 # weston-desktop-shell, weston-keyboard). The desktop-shell.so module
	 # fork/execs weston-desktop-shell at startup; if it is not executable the
	 # exec fails and the whole compositor aborts. Make sure the exec bit is set
	 # on every /usr/libexec helper (build_deb.sh normalize_stage also restores
	 # it, this keeps the pkgroot itself correct for any non-deb consumer).
	 if [ -d $(weston_PKGROOT)/usr/libexec ]; then \
	     find $(weston_PKGROOT)/usr/libexec -type f -exec chmod 0755 {} \; ; \
	 fi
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
	 # Equivalent of "systemctl enable weston": statically enable weston.service
	 # by creating the graphical.target.wants symlink (systemctl cannot run in
	 # this cross-build, so the WantedBy link is created directly).
	 ln -sf /lib/systemd/system/weston.service $(weston_PKGROOT)/etc/systemd/system/graphical.target.wants/weston.service
	 install -m 644 $(FBDIR)/src/system/weston/weston.png $(weston_PKGROOT)/usr/share/icons/hicolor/48x48/apps/weston.png
	 install -m 644 $(FBDIR)/src/system/weston/weston.desktop $(weston_PKGROOT)/usr/share/applications/weston.desktop
	 $(call fbprint_d,"weston")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/graphics/weston/debian. Requires 'make weston' to have
# populated the recipe pkgroot first. WESTON_DEB_PLATFORM (set above) is passed
# as the platform tag override.
weston_deb: weston
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/graphics/weston $(WESTON_DEB_PLATFORM)
