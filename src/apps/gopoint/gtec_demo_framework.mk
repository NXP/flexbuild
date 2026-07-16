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
gtec_demo_framework_SYSROOT := $(PKG_WORK_DIR)/gtec_demo_framework/recipe-sysroot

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
	 [ -f $(gtec_demo_framework_SYSROOT)/usr/bin/wayland-scanner ] && mv $(gtec_demo_framework_SYSROOT)/usr/bin/wayland-scanner $(gtec_demo_framework_SYSROOT)/usr/bin/wayland-scanner.bak || true
	 ln -sf /usr/bin/wayland-scanner $(gtec_demo_framework_SYSROOT)/usr/bin/wayland-scanner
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
	 [ -f $(gtec_demo_framework_SYSROOT)/usr/bin/wayland-scanner.bak ] && mv $(gtec_demo_framework_SYSROOT)/usr/bin/wayland-scanner.bak $(gtec_demo_framework_SYSROOT)/usr/bin/wayland-scanner || true
	 $(call fbprint_d,"gtec_demo_framework")
