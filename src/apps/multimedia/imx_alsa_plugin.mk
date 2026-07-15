# Copyright 2021-2023,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause

# depends on libasound2 and libasound2-dev

$(eval $(call pkg_dirs,imx_alsa_plugin,apps/multimedia))
imx_alsa_plugin_SYSROOT := $(PKG_WORK_DIR)/imx_alsa_plugin/recipe-sysroot

imx_alsa_plugin: alsa_lib imx_sw_pdm
	@$(call download_repo,imx_alsa_plugin,apps/multimedia)
	 $(call patch_apply,imx_alsa_plugin,apps/multimedia)
	 $(call pkg_make_sysroot,imx_alsa_plugin,alsa_lib imx_sw_pdm)
	 $(call pkg_prepare_build,imx_alsa_plugin)
	 cp -af $(imx_alsa_plugin_PKGROOT)/usr/include/imx-mm $(imx_alsa_plugin_SYSROOT)/usr/include
	 ln -sf libasound.so.2 $(imx_alsa_plugin_SYSROOT)/usr/lib/aarch64-linux-gnu/libasound.so
	 $(call fbprint_b,"imx_alsa_plugin")
	 cd $(imx_alsa_plugin_S)
	 sed -i 's/imx\///' asrc/asrc_pair.h asrc/asrc_pair.c
	 libtoolize --force --copy --automake
	 aclocal $(LOG_MUTE) && autoheader $(LOG_MUTE)
	 automake --foreign --copy --add-missing $(LOG_MUTE)
	 touch depcomp && autoconf $(LOG_MUTE)
	 ./configure --host=aarch64 CC="$(CROSS_COMPILE)gcc --sysroot=$(imx_alsa_plugin_SYSROOT)" \
	   --with-libtool-sysroot=$(imx_alsa_plugin_SYSROOT) \
	   --disable-silent-rules --disable-static --enable-swpdm \
	   CFLAGS="-O2 -Wall -W -pipe -g -I$(imx_alsa_plugin_PKGROOT)/usr/include" $(LOG_MUTE)
	 $(MAKE) install DESTDIR=$(imx_alsa_plugin_PKGROOT) $(LOG_MUTE)
	 $(call fbprint_d,"imx_alsa_plugin")
