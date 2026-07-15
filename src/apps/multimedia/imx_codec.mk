# Copyright 2021-2023,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause


# iMX multimedia codec libs

# option --enable-vpu only for imx6q/imx6dl


$(eval $(call pkg_dirs,imx_codec,apps/multimedia))

imx_codec:
	@$(call dl_by_wget,imx_codec_bin,imx_codec.bin)
	$(call pkg_check_sysroot,imx_codec)
	$(call pkg_prepare_build,imx_codec)
	cd $(MMDIR)
	if [ ! -d "$(imx_codec_S)" ]; then
		chmod +x $(FBDIR)/dl/imx_codec.bin
		$(FBDIR)/dl/imx_codec.bin --auto-accept --force $(LOG_MUTE)
		mv $(basename $(notdir $(repo_imx_codec_bin_url))) imx_codec
	fi
	$(call fbprint_b,"imx_codec")
	cd $(imx_codec_S)
	rm -rf $(imx_codec_PKGROOT)/usr/share/imx-mm/*-codec/build $(imx_codec_PKGROOT)/usr/lib/imx-mm/video-codec
	./configure CC="$(CROSS_COMPILE)gcc --sysroot=$(imx_codec_SYSROOT)" \
	   --enable-armv8 \
	   --disable-static \
	   --disable-vpu \
	   --prefix=/usr $(LOG_MUTE)
	$(MAKE) $(LOG_MUTE)
	$(MAKE) install DESTDIR=$(imx_codec_PKGROOT) $(LOG_MUTE)
	rm -rf $(imx_codec_PKGROOT)/usr/share/imx-mm/*-codec/build $(imx_codec_PKGROOT)/usr/lib/imx-mm/video-codec
	find $(imx_codec_PKGROOT)/usr/*/imx-mm -name *arm12* -o -name *arm11* -o -name *arm9* | xargs rm -f
	mkdir -p $(imx_codec_PKGROOT)/usr/lib
	for p in lib_aac_dec_arm_elinux.so.3 lib_mp3_dec_arm_elinux.so.2 lib_oggvorbis_dec_arm_elinux.so.2; do
	    cp -f $(imx_codec_PKGROOT)/usr/lib/imx-mm/audio-codec/$$p $(imx_codec_PKGROOT)/usr/lib/
	done
	$(call fbprint_d,"imx_codec")
