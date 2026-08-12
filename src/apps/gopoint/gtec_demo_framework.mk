# Copyright 2024,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause
# Description: i.MX Video to Texture application
# 
# depends on: glib-2.0 gstreamer1.0 gstreamer1.0-plugins-good packagegroup-qt6-imx qtbase qtdeclarative qtdeclarative-native
#

ifeq ($(CONFIG_SOC_IMX95),y)
  EXT_GTEC = "OpenGLES3:GL_EXT_color_buffer_float,OpenGLES3:GL_EXT_geometry_shader,OpenGLES3:GL_EXT_tessellation_shader"
  DEP_GTEC = mali_imx
else ifeq ($(CONFIG_SOC_IMX8M),y)
  EXT_GTEC = "OpenGLES:GL_VIV_direct_texture,OpenGLES3:GL_EXT_color_buffer_float"
  DEP_GTEC = gpu_viv
endif

$(eval $(call pkg_dirs,gtec_demo_framework,apps/gopoint))

GPNT_GPU_DESTDIR = /opt/imx-gpu-sdk/GLES2/
GPNT_GPU_SOURDIR = $(gtec_demo_framework_S)/build/Yocto/Ninja/release/DemoApps/GLES2

gtec_demo_framework: $(DEP_GTEC)
	@$(call download_repo,gtec_demo_framework,apps/gopoint)
	 $(call patch_apply,gtec_demo_framework,apps/gopoint)
	 $(call pkg_make_sysroot,gtec_demo_framework,$(DEP_GTEC))
	 $(call pkg_prepare_build,gtec_demo_framework)
	 $(call fbprint_b,"gtec_demo_framework")
	 export CC="$(CROSS_COMPILE)gcc --sysroot=$(gtec_demo_framework_SYSROOT) -L$(gtec_demo_framework_SYSROOT)/usr/lib"
	 export CXX="$(CROSS_COMPILE)g++ --sysroot=$(gtec_demo_framework_SYSROOT) -L$(gtec_demo_framework_SYSROOT)/usr/lib"
	 export FEATURES="ConsoleHost,EarlyAccess,EGL,GoogleUnitTest,Lib_NlohmannJson,Lib_pugixml,Test_RequireUserInputToExit,WindowHost,G2D,OpenGLES2,OpenCV4,Vulkan1.2,OpenGLES3.2,OpenCL1.2,OpenVX1.2"
	 # Point pkg-config at the recipe-sysroot so pkg_get_variable(wayland_scanner)
	 # resolves to the recipe-sysroot copy (which we replace with the NATIVE
	 # x86_64 wayland-scanner below). Otherwise cmake resolves it to the target
	 # aarch64 wayland-scanner in the base sysroot and tries to run it under
	 # qemu-binfmt, which fails to find /lib/ld-linux-aarch64.so.1.
	 export PKG_CONFIG_LIBDIR=$(gtec_demo_framework_SYSROOT)/usr/lib/pkgconfig:$(gtec_demo_framework_SYSROOT)/usr/lib/aarch64-linux-gnu/pkgconfig:$(gtec_demo_framework_SYSROOT)/usr/share/pkgconfig
	 export PKG_CONFIG_SYSROOT_DIR=$(gtec_demo_framework_SYSROOT)
	 export PKG_CONFIG_PATH=
	 # Force pkg-config (and therefore cmake's pkg_get_variable(wayland_scanner))
	 # to resolve to the NATIVE (x86_64) wayland-scanner instead of the target
	 # aarch64 one, otherwise it would be run under qemu-binfmt and fail to find
	 # /lib/ld-linux-aarch64.so.1. This mirrors the imx_camera_rotation.mk
	 # approach of pointing the build at the native scanner. No backup/restore is
	 # needed: the recipe-sysroot is a PRIVATE hardlink farm rebuilt on every run
	 # by pkg_make_sysroot (rm -rf + cp -al), and ln -sf only replaces the local
	 # hardlink, so the shared BASE_SYSROOT is never modified.
	 ln -sf /usr/bin/wayland-scanner $(gtec_demo_framework_SYSROOT)/usr/bin/wayland-scanner

	 # gpu_viv ships its own libgbm (in usr/lib) that exports the extra Vivante
	 # symbols (e.g. gbm_surface_set_in_fence_fd) that libEGL.so references.
	 # The base Debian sysroot also ships a mesa libgbm in the multiarch dir
	 # usr/lib/aarch64-linux-gnu with the same SONAME (libgbm.so.1) but WITHOUT
	 # those symbols. The linker resolves libEGL's NEEDED libgbm.so.1 to the
	 # mesa copy and fails with undefined references. Overlay the viv libgbm
	 # onto the multiarch path in this private recipe-sysroot so both locations
	 # provide the viv library.
	 if [ -f $(gtec_demo_framework_SYSROOT)/usr/lib/libgbm.so.1.0.0 ]; then \
	     ln -sfn ../libgbm.so.1.0.0 $(gtec_demo_framework_SYSROOT)/usr/lib/aarch64-linux-gnu/libgbm.so.1.0.0; \
	 fi
	 cd $(gtec_demo_framework_S)
	 source ./prepare.sh && export DESTDIR=''
	 # *DESTDIR* is for compiling, it is not the *DESTDIR* of flexbuild
	 # FslBuild.py -vvvvv -c install --BuildThreads $(JOBS) --CMakeInstallPrefix .
	 # --UseFeatures [$${FEATURES}] --UseExtensions [$${EXTENSIONS}] --Variants [WindowSystem=$${WINDOW_SYSTEM}]
	 # Compiling GLES2 DemoApp
	 for demoapp in Bloom Blur EightLayerBlend FractalShader LineBuilder101 ModelLoaderBasics S03_Transform S04_Projection S06_Texturing S07_EnvMapping S08_EnvMappingRefraction ; do
		cd $(gtec_demo_framework_S)/DemoApps/GLES2/$${demoapp}
		FslBuild.py --BuildThreads $(JOBS) --platform yocto --Variants [config=Release,FSL_GLES_NAME=vivante,WindowSystem=Wayland] --UseExtensions [$(EXT_GTEC)] --UseFeatures [$${FEATURES}] $(LOG_MUTE)
		mkdir -p $(gtec_demo_framework_PKGROOT)/$(GPNT_GPU_DESTDIR)/$${demoapp}___Wayland/Content
		cp -arf $(GPNT_GPU_SOURDIR)/$${demoapp}___Wayland/Content/* $(gtec_demo_framework_PKGROOT)/$(GPNT_GPU_DESTDIR)/$${demoapp}___Wayland/Content/
		cp -arf $(GPNT_GPU_SOURDIR)/$${demoapp}___Wayland/GLES2.$${demoapp}___Wayland $(gtec_demo_framework_PKGROOT)/$(GPNT_GPU_DESTDIR)/$${demoapp}___Wayland/
	 done
	 $(call fbprint_d,"gtec_demo_framework")


# Package the built runtime into a Debian .deb using the control dir under
# src/apps/gopoint/gtec_demo_framework/debian. Requires 'make gtec_demo_framework' to have
# populated the recipe pkgroot first.
gtec_demo_framework_deb: gtec_demo_framework
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/gopoint/gtec_demo_framework $(if $(filter y,$(CONFIG_SOC_IMX8M)),imx8m,)

