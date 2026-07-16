# Copyright 2025-2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause

$(eval $(call pkg_dirs,imx_video2texture,apps/gopoint))

imx_video2texture:
#imx_video2texture: gst_plugins_good
	@$(call download_repo,imx_video2texture,apps/gopoint)
	$(call patch_apply,imx_video2texture,apps/gopoint)
	$(call pkg_check_sysroot,imx_video2texture)
	$(call pkg_prepare_build,imx_video2texture)
	$(call fbprint_b,"imx_video2texture")
	export CC="$(CROSS_COMPILE)gcc --sysroot=$(imx_video2texture_SYSROOT)"
	export CXX="$(CROSS_COMPILE)g++ --sysroot=$(imx_video2texture_SYSROOT)"
	export PKG_CONFIG_SYSROOT_DIR="$(imx_video2texture_SYSROOT)"
	export CFLAGS="-O2 -I$(imx_video2texture_SYSROOT)/usr/include $(EXTRA_CFLAGS)"
	export LDFLAGS="-L$(imx_video2texture_SYSROOT)/usr/lib -L$(imx_video2texture_SYSROOT)/usr/lib/aarch64-linux-gnu $(EXTRA_LDFLAGS)"
	export LD_LIBRARY_PATH="$(imx_video2texture_SYSROOT)/usr/lib/aarch64-linux-gnu/libproxy:$(imx_video2texture_SYSROOT)/usr/lib/aarch64-linux-gnu:$(imx_video2texture_SYSROOT)/lib/aarch64-linux-gnu:$(LD_LIBRARY_PATH)"
	cd $(imx_video2texture_S)
	ln -sf /usr/aarch64-linux-gnu/lib/ld-linux-aarch64.so.1 /lib/ld-linux-aarch64.so.1
	mkdir -p $(imx_video2texture_SYSROOT)/usr/include/
	cp -f $(imx_video2texture_SYSROOT)/usr/include/gstimxcommon.h $(imx_video2texture_SYSROOT)/usr/include
	cmake -S $(imx_video2texture_S) -B $(imx_video2texture_B) -G 'Ninja' -DCMAKE_MAKE_PROGRAM=ninja \
		-DCMAKE_INSTALL_PREFIX=/usr \
		-DCMAKE_INSTALL_LIBDIR:PATH=lib \
		-DCMAKE_INSTALL_INCLUDEDIR:PATH=include \
		-DCMAKE_INSTALL_DATAROOTDIR:PATH=share \
		-DCMAKE_INSTALL_BINDIR:PATH=bin \
		-DCMAKE_INSTALL_SBINDIR:PATH=sbin \
		-DCMAKE_INSTALL_LIBEXECDIR:PATH=libexec \
		-DCMAKE_INSTALL_SYSCONFDIR:PATH=/etc \
		-DCMAKE_INSTALL_SO_NO_EXE=0 \
		-DCMAKE_NO_SYSTEM_FROM_IMPORTED=1 \
		-DCMAKE_EXPORT_COMPILE_COMMANDS:BOOL=ON  \
		-DQT_HOST_PATH:PATH=$(imx_video2texture_SYSROOT)/usr \
		-DCMAKE_BUILD_TYPE=Release \
		-DCMAKE_CXX_FLAGS="-include GLES2/gl2.h -include GLES2/gl2ext.h -DQT_OPENGL_ES_2" -DCMAKE_EXE_LINKER_FLAGS="-lGLESv2 -lEGL" \
		-DCMAKE_PREFIX_PATH=$(imx_video2texture_SYSROOT)/usr/lib/aarch64-linux-gnu/cmake/Qt6 \
		-DOPENGL_opengl_LIBRARY=$(imx_video2texture_SYSROOT)/usr/lib/aarch64-linux-gnu/libOpenGL.so \
		-Wno-dev $(LOG_MUTE)
	ninja -C $(imx_video2texture_B) -v all $(LOG_MUTE)
	rm -rf /lib/ld-linux-aarch64.so.1
	$(call fbprint_d,"imx_video2texture")
