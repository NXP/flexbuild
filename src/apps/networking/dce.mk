# Copyright 2017-2023,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause
#
#
# SDK Networking Components
#
# Yocto-like build. No package dependencies from this tree; builds against the
# read-only base sysroot and installs only into its own pkgroot (Yocto ${D}).
# The base sysroot is never modified. See include/pkgbuild.mk.

$(eval $(call pkg_dirs,dce,apps/networking))

dce:
	@$(call download_repo,dce,apps/networking,submod)
	 $(call patch_apply,dce,apps/networking)
	 $(call fbprint_b,"dce")
	 $(call pkg_make_sysroot,dce)
	 $(call pkg_prepare_build,dce)
	 cd $(dce_S)
	 sed -i 's|DESTDIR)/sbin|DESTDIR)/usr/bin|' Makefile
	 sed -i 's/-Wwrite-strings -Wno-error/-Wwrite-strings -fcommon -Wno-error/' lib/qbman_userspace/Makefile
	 $(MAKE) clean $(LOG_MUTE)
	 $(MAKE) ARCH=aarch64 $(LOG_MUTE)
	 $(MAKE) install DESTDIR=$(dce_PKGROOT) $(LOG_MUTE)
	 $(call fbprint_d,"dce")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/networking/dce/debian. Requires 'make dce' to have
# populated the recipe pkgroot first.
dce_deb: dce
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/networking/dce
