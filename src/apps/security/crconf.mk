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
	 $(call pkg_check_sysroot,crconf)
	 $(call pkg_prepare_build,crconf)
	 sed -i -e 's/CC =/CC ?=/' -e 's/DESTDIR=/DESTDIR?=/' $(crconf_S)/Makefile
	 cd $(crconf_S)
	 export CC="$(CROSS_COMPILE)gcc --sysroot=$(crconf_SYSROOT)"
	 export DESTDIR=$(crconf_PKGROOT)/usr/local
	 $(MAKE) clean $(LOG_MUTE)
	 $(MAKE) $(LOG_MUTE)
	 $(MAKE) install $(LOG_MUTE)
	 $(call fbprint_d,"crconf")
