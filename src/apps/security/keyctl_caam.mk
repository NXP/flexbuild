# Copyright 2017-2023,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause

# Yocto-like build. DEPENDS: openssl (consumed from its source tree via
# OPENSSL_PATH). Builds against a PRIVATE recipe-sysroot = base sysroot +
# dependency pkgroots and installs only into its own pkgroot (Yocto ${D}).
# The base sysroot is never modified. See include/pkgbuild.mk.

$(eval $(call pkg_dirs,keyctl_caam,apps/security))

keyctl_caam: openssl
	 @$(call download_repo,keyctl_caam,apps/security)
	 $(call patch_apply,keyctl_caam,apps/security)
	 $(call fbprint_b,"keyctl_caam")
	 $(call pkg_make_sysroot,keyctl_caam,openssl)
	 $(call pkg_prepare_build,keyctl_caam)
	 cd $(keyctl_caam_S)
	 export OPENSSL_PATH=$(openssl_S)
	 $(MAKE) CC="$(CROSS_COMPILE)gcc --sysroot=$(keyctl_caam_SYSROOT)" DESTDIR=$(keyctl_caam_PKGROOT) install $(LOG_MUTE)
	 $(call fbprint_d,"keyctl_caam")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/security/keyctl_caam/debian. Requires 'make keyctl_caam' to have
# populated the recipe pkgroot first.
keyctl_caam_deb: keyctl_caam
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/security/keyctl_caam
