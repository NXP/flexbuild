# Copyright 2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause

# This package supports all i.MX8/i.MX9 platforms, but in practice it is only
# built and used on the i.MX8M and i.MX95 platform.
ifeq ($(CONFIG_SOC_IMX95),y)
	DEP_CAMROTATION = imx_dpu_g2d mali_imx
else ifeq ($(CONFIG_SOC_IMX8M),y)
	DEP_CAMROTATION = imx_gpu_g2d gpu_viv
else ifeq ($(CONFIG_SOC_IMX8QM),y)
	DEP_CAMROTATION = gpu_viv imx_dpu_g2d
endif

$(eval $(call pkg_dirs,imx_camera_rotation,apps/gopoint))

imx_camera_rotation: libdrm $(DEP_CAMROTATION)
	@$(call download_repo,imx_camera_rotation,apps/gopoint)
	$(call patch_apply,imx_camera_rotation,apps/gopoint)
	$(call pkg_make_sysroot,imx_camera_rotation,libdrm $(DEP_CAMROTATION))
	$(call pkg_prepare_build,imx_camera_rotation)
	$(call fbprint_b,"imx_camera_rotation")
	export CC="$(CROSS_COMPILE)gcc --sysroot=$(imx_camera_rotation_SYSROOT)"
	export CXX="$(CROSS_COMPILE)g++ --sysroot=$(imx_camera_rotation_SYSROOT)"
	cd $(imx_camera_rotation_S)/demos
	make clean $(LOG_MUTE)
	#ln -sfn opencv4/opencv2 $(imx_camera_rotation_SYSROOT)/usr/include/opencv2
	ln -sfn ../libgbm.so $(imx_camera_rotation_SYSROOT)/usr/lib/aarch64-linux-gnu/libgbm.so
	ln -sfn blas/libblas.so.3     $(imx_camera_rotation_SYSROOT)/usr/lib/aarch64-linux-gnu/libblas.so.3
	ln -sfn lapack/liblapack.so.3 $(imx_camera_rotation_SYSROOT)/usr/lib/aarch64-linux-gnu/liblapack.so.3
	ln -sfn libproxy/libpxbackend-1.0.so $(imx_camera_rotation_SYSROOT)/usr/lib/aarch64-linux-gnu/libpxbackend-1.0.so
	# Force the demos Makefile to use the NATIVE (x86_64) wayland-scanner so it
	# does not fall back to running the target aarch64 wayland-scanner under
	# qemu-binfmt, which would require a host /lib/ld-linux-aarch64.so.1.
	$(MAKE) \
		WAYLAND_SCANNER=/usr/bin/wayland-scanner \
		CFLAGS="$$(PKG_CONFIG_SYSROOT_DIR=$(imx_camera_rotation_SYSROOT) pkg-config --cflags opencv4 wayland-client) \
		-Wall -g -L$(imx_camera_rotation_SYSROOT)/usr/lib/aarch64-linux-gnu \
		-Wl,-rpath-link,$(imx_camera_rotation_SYSROOT)/usr/lib/aarch64-linux-gnu \
		-Wl,-rpath-link,$(imx_camera_rotation_SYSROOT)/lib/aarch64-linux-gnu" \
		CXXFLAGS="$$(PKG_CONFIG_SYSROOT_DIR=$(imx_camera_rotation_SYSROOT) pkg-config --cflags opencv4 wayland-client) \
		-Wall -g -L$(imx_camera_rotation_SYSROOT)/usr/lib/aarch64-linux-gnu \
		-Wl,-rpath-link,$(imx_camera_rotation_SYSROOT)/usr/lib/aarch64-linux-gnu \
		-Wl,-rpath-link,$(imx_camera_rotation_SYSROOT)/lib/aarch64-linux-gnu" \
		LDFLAGS="-L$(imx_camera_rotation_SYSROOT)/usr/lib/aarch64-linux-gnu \
		-Wl,-rpath-link,$(imx_camera_rotation_SYSROOT)/usr/lib/aarch64-linux-gnu \
		-Wl,-rpath-link,$(imx_camera_rotation_SYSROOT)/lib/aarch64-linux-gnu -lwayland-client" $(LOG_MUTE)
	cd $(imx_camera_rotation_S)
	rm -rf $(imx_camera_rotation_B)
	QEMU_LD_PREFIX=$(imx_camera_rotation_SYSROOT) \
		LD_LIBRARY_PATH=/usr/lib/aarch64-linux-gnu:/usr/lib/aarch64-linux-gnu/libproxy:/lib/aarch64-linux-gnu \
		cmake \
		-S $(imx_camera_rotation_S) \
		-B $(imx_camera_rotation_B) \
		-D CMAKE_BUILD_TYPE=Release \
		-D CMAKE_EXPORT_COMPILE_COMMANDS=ON \
		-D QT_HOST_PATH=/usr \
		-D Qt6Core_Config_EXECUTABLE_MOC=/usr/lib/qt6/libexec/moc \
		-D Qt6Core_Config_EXECUTABLE_RCC=/usr/lib/qt6/libexec/rcc \
		-D CMAKE_SYSROOT="$(imx_camera_rotation_SYSROOT)" $(LOG_MUTE)
	QEMU_LD_PREFIX=$(imx_camera_rotation_SYSROOT) \
		LD_LIBRARY_PATH=/usr/lib/aarch64-linux-gnu:/usr/lib/aarch64-linux-gnu/libproxy:/lib/aarch64-linux-gnu \
		cmake --build $(imx_camera_rotation_B) $(LOG_MUTE)
	install -d $(imx_camera_rotation_PKGROOT)/$(GPNT_APPS_FOLDER)/scripts/multimedia/imx-camera-rotation/demos
	install -m 0755 $(imx_camera_rotation_B)/camera_rotation \
		$(imx_camera_rotation_PKGROOT)/$(GPNT_APPS_FOLDER)/scripts/multimedia/imx-camera-rotation
	install -m 0755 $(imx_camera_rotation_S)/demos/imx-camera-rotation-g2d/imx-camera-rotation-g2d \
		$(imx_camera_rotation_PKGROOT)/$(GPNT_APPS_FOLDER)/scripts/multimedia/imx-camera-rotation/demos
	install -m 0755 $(imx_camera_rotation_S)/demos/imx-camera-rotation-opencv/imx-camera-rotation-opencv \
		$(imx_camera_rotation_PKGROOT)/$(GPNT_APPS_FOLDER)/scripts/multimedia/imx-camera-rotation/demos
	install -m 0755 $(imx_camera_rotation_S)/demos/imx-camera-rotation-opengl/imx-camera-rotation-opengl \
		$(imx_camera_rotation_PKGROOT)/$(GPNT_APPS_FOLDER)/scripts/multimedia/imx-camera-rotation/demos
	$(call fbprint_d,"imx_camera_rotation")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/gopoint/imx_camera_rotation/debian. Requires 'make imx_camera_rotation' to have
# populated the recipe pkgroot first.
imx_camera_rotation_deb: imx_camera_rotation
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/gopoint/imx_camera_rotation $(if $(filter y,$(CONFIG_SOC_IMX8M)),imx8m,)
