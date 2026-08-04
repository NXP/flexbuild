# Copyright 2017-2023,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause


# DPAA1 Frame Manager User Space Library
#
# Yocto-like build. No package dependencies from this tree; builds against the
# read-only base sysroot and installs only into its own pkgroot (Yocto ${D})
# so downstream recipes (fmc) can compose a recipe-sysroot from it. The base
# sysroot is never modified. See include/pkgbuild.mk.

$(eval $(call pkg_dirs,fmlib,apps/networking))

fmlib:
	 @$(call download_repo,fmlib,apps/networking)
	 $(call patch_apply,fmlib,apps/networking)
	 $(call fbprint_b,"fmlib")
	 $(call pkg_make_sysroot,fmlib)
	 $(call pkg_prepare_build,fmlib)
	 cd $(fmlib_S)
	 export PREFIX=/usr
	 export DESTDIR=$(fmlib_PKGROOT)
	 export KERNEL_SRC=$(KERNEL_PATH)
	 export CFLAGS="-O2 -pipe -I$(fmlib_SYSROOT)/usr/include -I$(fmlib_SYSROOT)/usr/include/aarch64-linux-gnu"
	 $(MAKE) clean $(LOG_MUTE)
	 $(MAKE) $(LOG_MUTE)
	 $(MAKE) install-libfm-arm $(LOG_MUTE)
	 $(call fbprint_d,"fmlib")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/networking/fmlib/debian. Requires 'make fmlib' to have
# populated the recipe pkgroot first.
fmlib_deb: fmlib
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/networking/fmlib
