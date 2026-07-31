# Copyright 2025-2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause

$(eval $(call pkg_dirs,neo_ipa_uguzzi,apps/multimedia))

#neo_ipa_uguzzi:
neo_ipa_uguzzi: libcamera
	@$(call download_repo,neo_ipa_uguzzi,apps/multimedia)
	 $(call patch_apply,neo_ipa_uguzzi,apps/multimedia)
	 $(call pkg_make_sysroot,neo_ipa_uguzzi,libcamera)
	 $(call pkg_prepare_build,neo_ipa_uguzzi)
	 $(call fbprint_b,"neo_ipa_uguzzi")
	 cd $(neo_ipa_uguzzi_S)
	 sed -e 's%@TARGET_CROSS@%$(CROSS_COMPILE)%g' -e 's%@STAGING_DIR@%$(neo_ipa_uguzzi_SYSROOT)%g' \
	     -e 's%@DESTDIR@%$(neo_ipa_uguzzi_PKGROOT)%g' $(FBDIR)/src/system/meson.cross > meson.cross
	 rm -rf build
	 export C_INCLUDE_PATH="$(neo_ipa_uguzzi_SYSROOT)/usr/include/libcamera:$${C_INCLUDE_PATH}"
	 export CPLUS_INCLUDE_PATH="$(neo_ipa_uguzzi_SYSROOT)/usr/include/libcamera:$${CPLUS_INCLUDE_PATH}"
	 meson setup $(neo_ipa_uguzzi_B) \
		-Dc_link_args="-L$(neo_ipa_uguzzi_SYSROOT)/usr/lib" \
		-Dcpp_link_args="-L$(neo_ipa_uguzzi_SYSROOT)/usr/lib" \
		--prefix=/usr --buildtype=plain \
		--cross-file meson.cross \
		--libdir=lib \
		--wrap-mode=nodownload $(LOG_MUTE)
	 DESTDIR=$(neo_ipa_uguzzi_PKGROOT) ninja -C $(neo_ipa_uguzzi_B) install -v $(LOG_MUTE)
	 $(call fbprint_d,"neo_ipa_uguzzi")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/multimedia/neo_ipa_uguzzi/debian. Requires 'make neo_ipa_uguzzi' to have
# populated the recipe pkgroot first.
neo_ipa_uguzzi_deb: neo_ipa_uguzzi
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/multimedia/neo_ipa_uguzzi
