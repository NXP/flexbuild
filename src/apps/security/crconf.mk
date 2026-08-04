# Copyright 2017-2023,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause

# Yocto-like build. No package dependencies from this tree; builds against the
# read-only base sysroot and installs only into its own pkgroot (Yocto ${D}).
# The base sysroot is never modified. See include/pkgbuild.mk.

$(eval $(call pkg_dirs,crconf,apps/security))

crconf:
	 @$(call download_repo,crconf,apps/security)
	 $(call patch_apply,crconf,apps/security)
	 $(call fbprint_b,"crconf")
	 $(call pkg_make_sysroot,crconf)
	 $(call pkg_prepare_build,crconf)
	 sed -i -e 's/CC =/CC ?=/' -e 's/DESTDIR=/DESTDIR?=/' $(crconf_S)/Makefile
	 cd $(crconf_S)
	 export CC="$(CROSS_COMPILE)gcc --sysroot=$(crconf_SYSROOT)"
	 export DESTDIR=$(crconf_PKGROOT)/usr
	 $(MAKE) clean $(LOG_MUTE)
	 $(MAKE) $(LOG_MUTE)
	 $(MAKE) install $(LOG_MUTE)
	 $(call fbprint_d,"crconf")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/security/crconf/debian. Requires 'make crconf' to have
# populated the recipe pkgroot first.
crconf_deb: crconf
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/security/crconf
