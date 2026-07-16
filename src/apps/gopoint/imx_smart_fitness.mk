# Copyright 2024,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause

# Smart Fitness application on i.MX

# DEPENDS: glib-2.0 gstreamer1.0 nnstreamer cairo

$(eval $(call pkg_dirs,imx_smart_fitness,apps/gopoint))
imx_smart_fitness_SYSROOT := $(PKG_WORK_DIR)/imx_smart_fitness/recipe-sysroot

IMX_SMART_FITNESS_DIR = $(GPNT_APPS_FOLDER)/scripts/machine_learning/imx_smart_fitness

#imx_smart_fitness:
imx_smart_fitness: nnstreamer
	@$(call download_repo,imx_smart_fitness,apps/gopoint)
	 $(call patch_apply,imx_smart_fitness,apps/gopoint)
	 $(call pkg_make_sysroot,imx_smart_fitness,nnstreamer)
	 $(call pkg_prepare_build,imx_smart_fitness)
	 $(call fbprint_b,"imx_smart_fitness")
	 mkdir -p $(imx_smart_fitness_SYSROOT)/usr/include/ $(imx_smart_fitness_SYSROOT)/usr/lib/pkgconfig/ $(imx_smart_fitness_SYSROOT)/usr/lib/
	 cp -af $(imx_smart_fitness_SYSROOT)/usr/include/nnstreamer $(imx_smart_fitness_SYSROOT)/usr/include/
	 cp -af $(imx_smart_fitness_SYSROOT)/usr/lib/pkgconfig/gstreamer-* $(imx_smart_fitness_SYSROOT)/usr/lib/pkgconfig/
	 cp -af $(imx_smart_fitness_SYSROOT)/usr/lib/libgst* $(imx_smart_fitness_SYSROOT)/usr/lib/
	 cd $(imx_smart_fitness_S)
	 export CC="$(CROSS_COMPILE)gcc --sysroot=$(imx_smart_fitness_SYSROOT)"
	 export CXX="$(CROSS_COMPILE)g++ --sysroot=$(imx_smart_fitness_SYSROOT)"
	 export PKG_CONFIG_LIBDIR=$(imx_smart_fitness_SYSROOT)/usr/lib/pkgconfig
	 export PKG_CONFIG_PATH="$(imx_smart_fitness_SYSROOT)/usr/lib/pkgconfig:$(imx_smart_fitness_SYSROOT)/usr/share/pkgconfig:$(imx_smart_fitness_SYSROOT)/usr/lib/aarch64-linux-gnu/pkgconfig"
	 cmake  -S $(imx_smart_fitness_S) \
		-B $(imx_smart_fitness_B) \
		-DCMAKE_CXX_FLAGS="-I$(imx_smart_fitness_SYSROOT)/usr/include" \
		-DCMAKE_EXPORT_COMPILE_COMMANDS=ON \
		-DLIBRARY_PATH=$(imx_smart_fitness_SYSROOT)/usr/lib \
		-DCMAKE_BUILD_TYPE=release $(LOG_MUTE)
	 cmake --build $(imx_smart_fitness_B) --target all $(LOG_MUTE)
	 DESTDIR=$(imx_smart_fitness_PKGROOT) cmake --install $(imx_smart_fitness_B) --prefix /usr $(LOG_MUTE)
	 $(CROSS_COMPILE)strip --remove-section=.comment --remove-section=.note --strip-unneeded \
	 $(imx_smart_fitness_B)/src/imx-smart-fitness
	 install -m 0755 $(imx_smart_fitness_B)/src/imx-smart-fitness $(imx_smart_fitness_PKGROOT)/$(IMX_SMART_FITNESS_DIR)
	 $(call fbprint_d,"imx_smart_fitness")
