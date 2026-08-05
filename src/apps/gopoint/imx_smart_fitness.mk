# Copyright 2024,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause

# Smart Fitness application on i.MX

# DEPENDS: glib-2.0 gstreamer1.0 nnstreamer cairo

$(eval $(call pkg_dirs,imx_smart_fitness,apps/gopoint))

IMX_SMART_FITNESS_DIR = $(GPNT_APPS_FOLDER)/scripts/machine_learning/imx_smart_fitness

#imx_smart_fitness:
imx_smart_fitness: gstreamer gst_plugins_base nnstreamer
	@$(call download_repo,imx_smart_fitness,apps/gopoint)
	 $(call patch_apply,imx_smart_fitness,apps/gopoint)
	 $(call pkg_make_sysroot,imx_smart_fitness,gstreamer gst_plugins_base nnstreamer)
	 $(call pkg_prepare_build,imx_smart_fitness)
	 $(call fbprint_b,"imx_smart_fitness")
	 cd $(imx_smart_fitness_S)
	 export CC="$(CROSS_COMPILE)gcc --sysroot=$(imx_smart_fitness_SYSROOT) -I$(imx_smart_fitness_SYSROOT)/usr/include -I$(imx_smart_fitness_SYSROOT)/usr/include/gstreamer-1.0"
	 export CXX="$(CROSS_COMPILE)g++ --sysroot=$(imx_smart_fitness_SYSROOT) -I$(imx_smart_fitness_SYSROOT)/usr/include -I$(imx_smart_fitness_SYSROOT)/usr/include/gstreamer-1.0"
	 export PKG_CONFIG_LIBDIR=$(imx_smart_fitness_SYSROOT)/usr/lib/pkgconfig
	 export PKG_CONFIG_PATH="$(imx_smart_fitness_SYSROOT)/usr/lib/pkgconfig:$(imx_smart_fitness_SYSROOT)/usr/share/pkgconfig:$(imx_smart_fitness_SYSROOT)/usr/lib/aarch64-linux-gnu/pkgconfig"
	 export PKG_CONFIG_SYSROOT_DIR=$(imx_smart_fitness_SYSROOT)
	 cmake  -S $(imx_smart_fitness_S) \
		-B $(imx_smart_fitness_B) \
		-DCMAKE_CXX_FLAGS="-I$(imx_smart_fitness_SYSROOT)/usr/include -I$(imx_smart_fitness_SYSROOT)/usr/include/gstreamer-1.0" \
		-DCMAKE_EXPORT_COMPILE_COMMANDS=ON \
		-DLIBRARY_PATH=$(imx_smart_fitness_SYSROOT)/usr/lib \
		-DCMAKE_BUILD_TYPE=release $(LOG_MUTE)
	 cmake --build $(imx_smart_fitness_B) --target all $(LOG_MUTE)
	 DESTDIR=$(imx_smart_fitness_PKGROOT) cmake --install $(imx_smart_fitness_B) --prefix /usr $(LOG_MUTE)
	 $(CROSS_COMPILE)strip --remove-section=.comment --remove-section=.note --strip-unneeded \
	 $(imx_smart_fitness_B)/src/imx-smart-fitness
	 mkdir -p $(imx_smart_fitness_PKGROOT)/$(IMX_SMART_FITNESS_DIR)
	 install -m 0755 $(imx_smart_fitness_B)/src/imx-smart-fitness $(imx_smart_fitness_PKGROOT)/$(IMX_SMART_FITNESS_DIR)
	 $(call fbprint_d,"imx_smart_fitness")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/gopoint/imx_smart_fitness/debian. Requires 'make imx_smart_fitness' to have
# populated the recipe pkgroot first.
imx_smart_fitness_deb: imx_smart_fitness
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/gopoint/imx_smart_fitness
