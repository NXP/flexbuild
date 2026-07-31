# Copyright 2021-2023,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause


# iMX multimedia codec libs

# option --enable-vpu only for imx6q/imx6dl


# Derive the installer name automatically from the download URL defined in
# configs/sdk.yml (repo_imx_codec_bin_url), so bumping the version only
# needs a single change in the YAML.
#
# NOTE: parse_yaml.py emits the URL into configs/.sdk.cfg wrapped in literal
# double quotes (repo_imx_codec_bin_url="https://.../file.bin"), and make
# imports that value verbatim - including the quotes. Strip any leading or
# trailing double quotes before $(notdir), otherwise the trailing quote is
# carried into the installer name and later into the single-quoted flock string
# in dl_by_wget, producing an unbalanced quote and a bash syntax error.
imx_codec_URL     := $(subst ",,$(repo_imx_codec_bin_url))
imx_codec_INSTALLER := $(notdir $(imx_codec_URL))


$(eval $(call pkg_dirs,imx_codec,apps/multimedia))

imx_codec:
	@$(call dl_by_wget,imx_codec_bin,$(imx_codec_INSTALLER))
	$(call pkg_make_sysroot,imx_codec)
	$(call pkg_prepare_build,imx_codec)
	cd $(MMDIR)
	if [ ! -d "$(imx_codec_S)" ]; then
		chmod +x $(FBDIR)/dl/$(imx_codec_INSTALLER)
		$(FBDIR)/dl/$(imx_codec_INSTALLER) --auto-accept --force $(LOG_MUTE)
		mv $(basename $(imx_codec_INSTALLER)) imx_codec
	fi
	$(call fbprint_b,"imx_codec")
	cd $(imx_codec_S)
	./configure CC="$(CROSS_COMPILE)gcc --sysroot=$(imx_codec_SYSROOT)" \
	   --enable-armv8 \
	   --disable-static \
	   --disable-vpu \
	   --prefix=/usr $(LOG_MUTE)
	$(MAKE) $(LOG_MUTE)
	$(MAKE) install DESTDIR=$(imx_codec_PKGROOT) $(LOG_MUTE)
	# Move the audio-codec shared libraries (and their symlinks) from
	# usr/lib/imx-mm/audio-codec/ up into usr/lib/, leaving the 'wrap'
	# subdirectory in place. Use maxdepth 1 so only the top-level files
	# under audio-codec/ are relocated, not the contents of wrap/.
	find $(imx_codec_PKGROOT)/usr/lib/imx-mm/audio-codec -maxdepth 1 \( -type f -o -type l \) \
	   -exec mv -t $(imx_codec_PKGROOT)/usr/lib/ {} +
	$(call fbprint_d,"imx_codec")



# Package the built runtime into a Debian .deb using the control dir under
# src/apps/multimedia/imx_codec/debian. Requires 'make imx_codec' to have
# populated the recipe pkgroot first.
imx_codec_deb: imx_codec
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/multimedia/imx_codec
