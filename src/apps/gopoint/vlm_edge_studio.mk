# Copyright 2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause
#
# vlm_edge_studio - NXP launcher (Qt/QML) for Visual Language Models (VLMs)
# accelerated by the Ara240 DNPU at the edge.
#
# Mirrors the Yocto recipe (meta-nxp-demo-experience:
# recipes-examples/imx-vlm-edge-studio/imx-vlm-edge-studio_1.0.1.bb), which
# inherits qt6-cmake, builds with OpenGL ES (USE_GLES=ON) for embedded targets,
# and installs the prebuilt share/doc trees + launcher scripts from the source.
#
# Depends on the Qt6 host tools (native /usr), the cross Qt libraries in the
# base sysroot, plus the GStreamer stack (gstreamer, gst_plugins_base) and
# libdrm composed into the private recipe-sysroot. The GLES/EGL libraries come
# from the base sysroot. See include/pkgbuild.mk.

VLM_DEPS := gstreamer gst_plugins_base libdrm

$(eval $(call pkg_dirs,vlm_edge_studio,apps/gopoint,$(VLM_DEPS)))

VLM_STAGING_LIBDIR := $(vlm_edge_studio_SYSROOT)/usr/lib/aarch64-linux-gnu
VLM_STAGING_INCDIR := $(vlm_edge_studio_SYSROOT)/usr/include

# pkg-config search path inside the recipe-sysroot: the GStreamer .pc files
# land under usr/lib/pkgconfig while the base-sysroot .pc files are under the
# multiarch usr/lib/aarch64-linux-gnu/pkgconfig and usr/share/pkgconfig dirs.
VLM_PKGCFG := $(vlm_edge_studio_SYSROOT)/usr/lib/pkgconfig:$(vlm_edge_studio_SYSROOT)/usr/lib/aarch64-linux-gnu/pkgconfig:$(vlm_edge_studio_SYSROOT)/usr/share/pkgconfig

vlm_edge_studio: $(VLM_DEPS)
	@$(call download_repo,vlm_edge_studio,apps/gopoint)
	 $(call patch_apply,vlm_edge_studio,apps/gopoint)
	 $(call pkg_make_sysroot,vlm_edge_studio,$(VLM_DEPS))
	 $(call pkg_prepare_build,vlm_edge_studio)
	 $(call fbprint_b,"vlm_edge_studio")
	 export CC="$(CROSS_COMPILE)gcc --sysroot=$(vlm_edge_studio_SYSROOT)"
	 export CXX="$(CROSS_COMPILE)g++ --sysroot=$(vlm_edge_studio_SYSROOT)"
	 export PKG_CONFIG_SYSROOT_DIR="$(vlm_edge_studio_SYSROOT)"
	 export PKG_CONFIG_LIBDIR="$(VLM_PKGCFG)"
	 QEMU_LD_PREFIX=$(vlm_edge_studio_SYSROOT) \
		cmake \
		-S $(vlm_edge_studio_S) \
		-B $(vlm_edge_studio_B) \
		-D CMAKE_BUILD_TYPE=Release \
		-D USE_GLES=ON \
		-D OpenGL_GL_PREFERENCE=GLVND \
		-D OPENGL_INCLUDE_DIR=$(VLM_STAGING_INCDIR) \
		-D OPENGL_opengl_LIBRARY=$(VLM_STAGING_LIBDIR)/libGLESv2.so \
		-D OPENGL_glx_LIBRARY=$(VLM_STAGING_LIBDIR)/libEGL.so \
		-D OPENGL_egl_LIBRARY=$(VLM_STAGING_LIBDIR)/libEGL.so \
		-D OPENGL_gles2_LIBRARY=$(VLM_STAGING_LIBDIR)/libGLESv2.so \
		-D OPENGL_gles3_LIBRARY=$(VLM_STAGING_LIBDIR)/libGLESv2.so \
		-D QT_HOST_PATH=/usr \
		-D Qt6Core_Config_EXECUTABLE_MOC=/usr/lib/qt6/libexec/moc \
		-D Qt6Core_Config_EXECUTABLE_RCC=/usr/lib/qt6/libexec/rcc \
		-D CMAKE_SYSROOT="$(vlm_edge_studio_SYSROOT)" \
		-D CMAKE_EXE_LINKER_FLAGS="-L$(vlm_edge_studio_SYSROOT)/usr/lib -Wl,--copy-dt-needed-entries -Wl,--allow-shlib-undefined" $(LOG_MUTE)
	 QEMU_LD_PREFIX=$(vlm_edge_studio_SYSROOT) \
		cmake --build $(vlm_edge_studio_B) $(LOG_MUTE)
	 # Install the built binary and the prebuilt share/doc trees + scripts,
	 # matching the Yocto do_install.
	 install -d $(vlm_edge_studio_PKGROOT)/usr/share/vlm-edge-studio
	 cp -rf $(vlm_edge_studio_S)/vlm-edge-studio/usr/share/vlm-edge-studio $(vlm_edge_studio_PKGROOT)/usr/share
	 install -m 0755 $(vlm_edge_studio_B)/bin/vlm_edge_studio $(vlm_edge_studio_PKGROOT)/usr/share/vlm-edge-studio
	 install -d $(vlm_edge_studio_PKGROOT)/usr/share/doc/vlm-edge-studio
	 cp -rf $(vlm_edge_studio_S)/vlm-edge-studio/usr/share/doc/vlm-edge-studio $(vlm_edge_studio_PKGROOT)/usr/share/doc
	 install -d $(vlm_edge_studio_PKGROOT)/usr/bin
	 install -m 0755 $(vlm_edge_studio_S)/vlm-edge-studio/usr/share/vlm-edge-studio/scripts/run_vlm_edge_studio $(vlm_edge_studio_PKGROOT)/usr/bin/run_vlm_edge_studio
	 install -m 0755 $(vlm_edge_studio_S)/scripts/launch_vlm_edge_studio.sh $(vlm_edge_studio_PKGROOT)/usr/share/vlm-edge-studio/
	 $(call fbprint_d,"vlm_edge_studio")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/gopoint/vlm_edge_studio/debian. Requires 'make vlm_edge_studio' to
# have populated the recipe pkgroot first.
vlm_edge_studio_deb: vlm_edge_studio
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/gopoint/vlm_edge_studio
