# Copyright 2025-2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause

# section: iMX multimedia
# description: NXP Audio Front End (AFE) for incorporating Voice Assistants

$(eval $(call pkg_dirs,nxp_afe,apps/multimedia))

#nxp_afe:
nxp_afe: alsa_lib
	@$(call download_repo,nxp_afe,apps/multimedia)
	 $(call patch_apply,nxp_afe,apps/multimedia)
	 $(call fbprint_b,"nxp_afe")
	 $(call pkg_make_sysroot,nxp_afe,alsa_lib)
	 $(call pkg_prepare_build,nxp_afe)
	 cd $(nxp_afe_S)
	 export CC="$(CROSS_COMPILE)gcc --sysroot=$(nxp_afe_SYSROOT)"
	 export CXX="$(CROSS_COMPILE)g++ --sysroot=$(nxp_afe_SYSROOT)"
	 export INSTALLDIR=$(nxp_afe_S)/deploy_afe
	 sed -i '/^INSTALLDIR/c INSTALLDIR := ./deploy_afe' makefile
	 $(MAKE) clean $(LOG_MUTE)
	 $(MAKE) all $(LOG_MUTE)
	 install -d $(nxp_afe_PKGROOT)/usr/lib/nxp-afe
	 install -d $(nxp_afe_PKGROOT)/unit_tests/nxp-afe
	 install -m 0644 deploy_afe/*.so.1.0 $(nxp_afe_PKGROOT)/usr/lib/nxp-afe
	 ln -sf -r $(nxp_afe_PKGROOT)/usr/lib/nxp-afe/libdummyimpl.so.1.0 $(nxp_afe_PKGROOT)/usr/lib/nxp-afe/libdummyimpl.so
	 install -m 0755 deploy_afe/afe $(nxp_afe_PKGROOT)/unit_tests/nxp-afe
	 install -m 0644 deploy_afe/asound.conf*    $(nxp_afe_PKGROOT)/unit_tests/nxp-afe
	 install -m 0644 deploy_afe/TODO.md    $(nxp_afe_PKGROOT)/unit_tests/nxp-afe
	 install -m 0755 deploy_afe/UAC_VCOM_composite.sh  $(nxp_afe_PKGROOT)/unit_tests/nxp-afe
	 $(call fbprint_d,"imx_afe")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/gopoint/nxp_afe/debian. Requires 'make nxp_afe' to have
# populated the recipe pkgroot first.
nxp_afe_deb: nxp_afe
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/gopoint/nxp_afe
