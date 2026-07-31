# Copyright 2021-2023,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause

# depends on libasound2 and libasound2-dev

$(eval $(call pkg_dirs,imx_alsa_plugin,apps/multimedia))
imx_alsa_plugin_KUAPIINC := $(imx_alsa_plugin_SYSROOT)/usr/include-kuapi

imx_alsa_plugin: alsa_lib imx_sw_pdm $(KHEADER_FILE)
	@$(call download_repo,imx_alsa_plugin,apps/multimedia)
	 $(call patch_apply,imx_alsa_plugin,apps/multimedia)
	 $(call pkg_make_sysroot,imx_alsa_plugin,alsa_lib imx_sw_pdm)
	 $(call pkg_prepare_build,imx_alsa_plugin)
	 # imx-mm headers are provided by the imx_sw_pdm dependency and were already
	 # merged into the recipe-sysroot by pkg_make_sysroot above. Source from the
	 # dependency pkgroot (guarded) rather than this recipe's own pkgroot, which
	 # pkg_prepare_build empties.
	 mkdir -p $(imx_alsa_plugin_SYSROOT)/usr/include
	 cp -af $(imx_sw_pdm_PKGROOT)/usr/include/imx-mm $(imx_alsa_plugin_SYSROOT)/usr/include 2>/dev/null || true
	 # asrc_pair.c uses NXP compress-offload extensions (SNDRV_COMPRESS_TASK_*,
	 # snd_codec.pcm_format, snd_codec_options.src_d) that exist only in the NXP
	 # kernel uapi sound headers. The base sysroot ships the older Debian copy and
	 # the toolchain built-in dir (/usr/aarch64-linux-gnu/include/sound) also has an
	 # older copy that GCC searches BEFORE the sysroot usr/include, so overlaying at
	 # usr/include/sound would be shadowed. Stage the NXP kernel headers into a
	 # non-standard include dir and add a plain -I (searched before built-in dirs).
	 mkdir -p $(imx_alsa_plugin_KUAPIINC)
	 cp -af --remove-destination $(PKG_PKGROOT_DIR)/kheader/usr/include/sound $(imx_alsa_plugin_KUAPIINC)/ 2>/dev/null || true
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
	   CPPFLAGS="-I$(imx_alsa_plugin_KUAPIINC)" \
	   CFLAGS="-O2 -Wall -W -pipe -g -I$(imx_alsa_plugin_KUAPIINC) -I$(imx_alsa_plugin_SYSROOT)/usr/include" $(LOG_MUTE)
	 $(MAKE) install DESTDIR=$(imx_alsa_plugin_PKGROOT) $(LOG_MUTE)
	 $(call fbprint_d,"imx_alsa_plugin")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/multimedia/imx_alsa_plugin/debian. Requires 'make imx_alsa_plugin' to have
# populated the recipe pkgroot first.
imx_alsa_plugin_deb: imx_alsa_plugin
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/multimedia/imx_alsa_plugin
